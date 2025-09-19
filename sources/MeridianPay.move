module meridianpay_core::MeridianPay {
    use std::signer;
    use std::table;
    use std::string::utf8;
    use std::option::{Self, Option};
    use aptos_framework::event;
    use aptos_framework::fungible_asset::{Self, Metadata, TransferRef};
    use aptos_framework::object::{Self, Object};
    use aptos_framework::primary_fungible_store;
    use aptos_framework::account;

    use dex_contract::pool_v3;

    const ASSET_SYMBOL: vector<u8> = b"MERIDIANPAY_CORE";

    /// 错误代码，用于处理各种异常情况
    /// The order with this ID already exists.
    const EORDER_ALREADY_EXISTS: u64 = 1;

    /// The specified order was not found.
    const EORDER_NOT_FOUND: u64 = 2;

    /// The specified merchant is invalid.
    const EINVALID_MERCHANT: u64 = 3;

    /// The caller does not have the required permissions to perform this action.
    const EINVALID_CALLER: u64 = 4;

    /// The order has already been paid or completed.
    const EORDER_ALREADY_PAID: u64 = 5;

    /// The DEX swap operation failed.
    const EDEX_SWAP_FAILED: u64 = 6;

    /// The asset type is not what was expected.
    const EUNEXPECTED_ASSET_TYPE: u64 = 7;

    /// The deposit operation failed.
    const EDEPOSIT_FAILED: u64 = 8;

    /// The transferred amount is insufficient.
    const ETRANSFER_AMOUNT_INSUFFICIENT: u64 = 9;

    /// 订单信息结构体，存储在链上
    /// orders 表中维护的就是已经支付并处于托管状态的订单。每次成功调用 pay_and_escrow 都会在这里添加一个新的 Order 条目。
    struct Order has key, store {
        order_id: u64, // 订单的唯一标识符
        merchant_address: address, // 商家地址
        buyer_address: address, // 买家地址
        escrowed_asset_metadata: Object<Metadata>, // 托管的资产类型
        escrowed_amount: u64, // 托管的资产数量
        is_completed: bool // 订单是否已完成
    }

    /// 存储所有订单的资源
    struct Orders has key, store {
        // 使用表（table）来管理所有订单
        orders: table::Table<u64, Order>,
        transfer_ref: TransferRef
    }

    #[event]
    struct OrderCreated has drop, store {
        order_id: u64,
        buyer: address,
        merchant: address,
        token_type: Object<Metadata>,
        amount: u64
    }

    #[event]
    struct OrderReleased has drop, store {
        order_id: u64,
        buyer: address,
        merchant: address,
        token_type: Object<Metadata>,
        amount: u64
    }

    #[event]
    struct OrderRefunded has drop, store {
        order_id: u64,
        buyer: address,
        merchant: address,
        token_type: Object<Metadata>,
        amount: u64
    }

    #[event]
    struct NonEscrowPaymentCompleted has drop, store {
        buyer: address,
        merchant: address,
        token_type: Object<Metadata>,
        amount: u64
    }

    struct OrderView has copy, drop, store {
        order_id: u64,
        merchant_address: address,
        buyer_address: address,
        escrowed_asset_metadata: Object<Metadata>,
        escrowed_amount: u64,
        is_completed: bool
    }

    // --- 核心方法 ---

    /// 工厂函数：创建一个新的协议对象，并初始化订单存储
    public entry fun create_protocol(admin: &signer) {
        // 创建一个新的、独立的、具名的对象
        let constructor_ref = object::create_named_object(admin, ASSET_SYMBOL);

        primary_fungible_store::create_primary_store_enabled_fungible_asset(
            &constructor_ref,
            option::none(),
            utf8(b"MeridianPay Protocol Asset"), /* name */
            utf8(ASSET_SYMBOL), /* symbol */
            8, /* decimals */
            utf8(b"http://example.com/favicon.ico"), /* icon */
            utf8(b"http://example.com") /* project */
        );

        // 为新对象生成一个签名者
        let object_signer = object::generate_signer(&constructor_ref);

        let transfer_ref = fungible_asset::generate_transfer_ref(&constructor_ref);

        move_to(
            &object_signer,
            Orders { orders: table::new(), transfer_ref }
        );
    }

    /// 非托管式支付函数，资金直接从买家转移到商家
    public entry fun non_escrow_pay(
        buyer: &signer,
        merchant_address: address,
        paid_asset_type: Object<Metadata>,
        paid_amount: u64
    ) {
        assert!(account::exists_at(merchant_address), EINVALID_MERCHANT);

        // 从买家账户中提取资产
        let paid_asset = fungible_asset::withdraw(buyer, paid_asset_type, paid_amount);

        // 将资产直接存入商家账户
        let merchant_store =
            primary_fungible_store::ensure_primary_store_exists(
                merchant_address, paid_asset_type
            );
        fungible_asset::deposit(merchant_store, paid_asset);

        event::emit(
            NonEscrowPaymentCompleted {
                buyer: signer::address_of(buyer),
                merchant: merchant_address,
                token_type: paid_asset_type,
                amount: paid_amount
            }
        );
    }

    /// 支付和托管函数，供买家调用
    public entry fun pay_and_escrow(
        buyer: &signer,
        protocol_address: address,
        order_id: u64,
        merchant_address: address,
        paid_asset_type: Object<Metadata>,
        paid_amount: u64,
        // 商家期望收到的资产的元数据对象，例如 APT 的 Metadata
        target_asset_type: Object<Metadata>,
        // 用于 DEX 路由的参数
        _amount_out_min: u64,
        sqrt_price_limit: u128,
        fee_tier: u8
    ) acquires Orders {
        let buyer_address = signer::address_of(buyer);
        let my_address = protocol_address;

        assert!(account::exists_at(merchant_address), EINVALID_MERCHANT);

        // 1. 验证订单ID是否重复
        // assert! 验证了订单 ID 的唯一性，这是为了保证数据的完整性和防止重复创建。
        // 由于一个订单 ID 只能被创建一次，这就间接实现了防止重复支付。
        // orders 表中维护的正是已支付的、处于托管状态的订单。
        let orders_ref = borrow_global_mut<Orders>(my_address);
        assert!(!orders_ref.orders.contains(order_id), EORDER_ALREADY_EXISTS);

        // ✅ 2. 从买家账户中提取资产
        let my_store =
            primary_fungible_store::ensure_primary_store_exists(
                my_address, target_asset_type
            );
        let paid_asset = fungible_asset::withdraw(buyer, paid_asset_type, paid_amount);

        let (escrowed_asset, final_metadata, final_amount);

        // 3. 检查支付币种是否与目标币种一致，并进行兑换
        let paid_asset_metadata = fungible_asset::metadata_from_asset(&paid_asset);

        if (paid_asset_metadata != target_asset_type) {
            // 如果不一致，调用 DEX 的 swap 函数进行兑换
            // 兑换后的资产会直接返回
            // 获取流动性池对象
            let (pool_exists, pool_obj) =
                pool_v3::liquidity_pool_address_safe(
                    paid_asset_metadata, target_asset_type, fee_tier
                );
            assert!(pool_exists, EDEX_SWAP_FAILED);

            let pool_object =
                object::address_to_object<pool_v3::LiquidityPoolV3>(pool_obj);

            // 调用 pool_v3::swap
            let (amount_out, swapped_asset, fa_out) =
                pool_v3::swap(
                    pool_object, // 流动性池对象
                    true, // _a2b: true 表示从paid_asset到target_asset_type
                    true, // _by_amount_in: true 表示固定输入量
                    fungible_asset::amount(&paid_asset),
                    paid_asset, // 输入资产
                    sqrt_price_limit // 价格限制
                );

            // ✅  Check if fa_out has zero amount before destroying it.
            if (fungible_asset::amount(&fa_out) == 0) {
                fungible_asset::destroy_zero(fa_out);
            } else {
                // Handle non-zero amount if necessary, or let it revert.
                // For a successful swap, this should be zero.
                abort(EUNEXPECTED_ASSET_TYPE);
            };

            // 将兑换后的资产和信息赋值给变量
            escrowed_asset = swapped_asset;
            final_metadata = target_asset_type;
            final_amount = amount_out;
        } else {
            // 如果一致，直接使用收到的资产
            escrowed_asset = paid_asset;
            let amount = fungible_asset::amount(&escrowed_asset);
            final_metadata = paid_asset_metadata;
            final_amount = amount;
        };

        // 4. 将托管资产存入合约的 FungibleStore
        fungible_asset::deposit(my_store, escrowed_asset);

        // 5. 将订单信息存入合约
        let new_order = Order {
            order_id,
            merchant_address,
            buyer_address,
            escrowed_asset_metadata: final_metadata,
            escrowed_amount: final_amount,
            is_completed: false
        };
        orders_ref.orders.add(order_id, new_order);

        // ✅ 发出事件，通知外部系统新订单已创建
        event::emit(
            OrderCreated {
                order_id,
                buyer: buyer_address,
                merchant: merchant_address,
                token_type: final_metadata,
                amount: final_amount
            }
        );
    }

    /// 释放托管资产给商家
    public entry fun release(
        user: &signer, protocol_address: address, order_id: u64
    ) acquires Orders {
        let user_address = signer::address_of(user);
        let my_address = protocol_address;

        let orders_ref = borrow_global_mut<Orders>(my_address);
        assert!(orders_ref.orders.contains(order_id), EORDER_NOT_FOUND);

        let order_ref = orders_ref.orders.borrow_mut(order_id);
        assert!(!order_ref.is_completed, EORDER_ALREADY_PAID);

        let merchant_address = order_ref.merchant_address;
        // 当交易流程出现异常时，它赋予买家解决问题的能力，而不是让买家被动地等待商家或平台方的行动。
        assert!(
            user_address == order_ref.buyer_address || user_address == merchant_address,
            EINVALID_CALLER
        );

        // 从合约中提取资产
        let transfer_ref = &orders_ref.transfer_ref;
        let my_store =
            primary_fungible_store::primary_store(
                my_address, order_ref.escrowed_asset_metadata
            );
        let escrowed_asset =
            fungible_asset::withdraw_with_ref(
                transfer_ref,
                my_store,
                order_ref.escrowed_amount
            );

        // 将资产存入商家账户
        let merchant_store =
            primary_fungible_store::create_primary_store(
                merchant_address, order_ref.escrowed_asset_metadata
            );
        fungible_asset::deposit(merchant_store, escrowed_asset);

        // 标记订单已完成
        order_ref.is_completed = true;

        event::emit(
            OrderReleased {
                order_id: order_ref.order_id,
                buyer: order_ref.buyer_address,
                merchant: order_ref.merchant_address,
                token_type: order_ref.escrowed_asset_metadata,
                amount: order_ref.escrowed_amount
            }
        )
    }

    /// 退还托管资产给买家
    public entry fun refund(
        user: &signer, protocol_address: address, order_id: u64
    ) acquires Orders {
        let user_address = signer::address_of(user);
        let my_address = protocol_address;

        let orders_ref = borrow_global_mut<Orders>(my_address);
        assert!(orders_ref.orders.contains(order_id), EORDER_NOT_FOUND);

        let order_ref = orders_ref.orders.borrow_mut(order_id);
        assert!(!order_ref.is_completed, EORDER_ALREADY_PAID);

        let buyer_address = order_ref.buyer_address;
        let merchant_address = order_ref.merchant_address;
        assert!(
            user_address == buyer_address || user_address == merchant_address,
            EINVALID_CALLER
        );

        let transfer_ref = &orders_ref.transfer_ref;
        let my_store =
            primary_fungible_store::primary_store(
                my_address, order_ref.escrowed_asset_metadata
            );
        let escrowed_asset =
            fungible_asset::withdraw_with_ref(
                transfer_ref, my_store, order_ref.escrowed_amount
            );

        let buyer_store =
            primary_fungible_store::create_primary_store(
                buyer_address, order_ref.escrowed_asset_metadata
            );
        fungible_asset::deposit(buyer_store, escrowed_asset);

        order_ref.is_completed = true;

        event::emit(
            OrderRefunded {
                order_id: order_ref.order_id,
                buyer: order_ref.buyer_address,
                merchant: order_ref.merchant_address,
                token_type: order_ref.escrowed_asset_metadata,
                amount: order_ref.escrowed_amount
            }
        )
    }

    #[view]
    public fun get_order(protocol_address: address, order_id: u64): Option<OrderView> acquires Orders {
        let my_address = protocol_address;
        let orders_ref = borrow_global<Orders>(my_address);

        if (orders_ref.orders.contains(order_id)) {
            let order_ref = orders_ref.orders.borrow(order_id);

            let order_view = OrderView {
                order_id: order_ref.order_id,
                merchant_address: order_ref.merchant_address,
                buyer_address: order_ref.buyer_address,
                escrowed_asset_metadata: order_ref.escrowed_asset_metadata,
                escrowed_amount: order_ref.escrowed_amount,
                is_completed: order_ref.is_completed
            };
            option::some(order_view)
        } else {
            option::none()
        }
    }

    #[view]
    public fun get_protocol_address(deployer_address: address): address {
        object::create_object_address(&deployer_address, ASSET_SYMBOL)
    }

    #[test_only]
    use std::debug::print;

    #[test]
    fun test_function() {
        print(&utf8(b"Hello, world!"));
    }

    #[test(admin = @0x1)]
    fun test_create_protocol(admin: &signer) {
        create_protocol(admin);

        // --- 2. 验证协议对象是否已存在 ---
        // 获取协议地址。
        let protocol_address = get_protocol_address(signer::address_of(admin));

        // 使用 exists_at 函数来验证该地址下是否已经存在一个 Orders 资源。
        // 如果 exists_at 返回 false，测试就会失败。
        assert!(
            aptos_framework::account::exists_at(protocol_address),
            1 // 这是一个自定义的错误代码，可以随意设置
        );

        // 验证 Orders 资源是否确实存在于该地址下。
        assert!(exists<Orders>(protocol_address), 2);
    }
}

