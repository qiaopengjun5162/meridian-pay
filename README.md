
# Meridian Pay

[](https://www.google.com/search?q=LICENSE)
[](https://www.google.com/search?q=https://github.com/YOUR_USERNAME/meridian-pay/actions)
[](https://www.google.com/search?q=%23)

> 一个基于 Aptos 的去中心化、可组合的支付协议工厂。

Meridian Pay 不仅仅是一个支付应用，它是一个为 Aptos 生态系统设计的底层支付基础设施。通过其独特的“协议工厂”模式，Meridian Pay 允许任何人或 DApp 无需许可地创建和部署自己独立的、功能完备的支付协议实例，从而赋能各类去中心化商业场景。

-----

## 解决的核心问题

在当前的 Web3 生态中，交易和支付流程依然存在诸多挑战：

* **🤝 信任缺失**: 在 C2C 和服务交易中，买卖双方难以建立信任，需要一个可靠的资金托管方。
* **🔄 价值摩擦**: 用户持有的代币与商家期望接收的代币往往不一致，兑换流程增加了用户的操作成本和风险。
* **⚙️ 重复开发**: DApp 开发者需要重复构建支付和托管逻辑，浪费精力且难以保证安全性。
* **🧩 可组合性差**: 缺乏统一的支付接口标准，使得不同的应用和服务难以像乐高积木一样进行组合。

## ✨ 核心功能

Meridian Pay 通过一套标准化的智能合约接口，提供了以下核心功能：

* **🚀 协议工厂 (Protocol Factory)**

  * 无需许可，任何人都可以调用 `create_protocol` 来创建和部署自己独立的支付协议实例，拥有专属的链上地址和账本。

* **🛡️ 安全托管支付 (Secure Escrow)**

  * 支持买家付款后资金由协议安全托管，交易完成后由买家或卖家确认释放，或在出现争议时退款，保障交易双方的资金安全。

* **🔗 内置代币兑换 (Built-in Swap)**

  * 在托管支付流程中无缝集成了 DEX，允许买家使用一种代币支付，协议会自动将其兑换为商家期望接收的另一种代币。

* **💸 即时直接支付 (Direct Pay)**

  * 提供了一个简化的 `non_escrow_pay` 功能，用于高信任度的场景下，资金直接从买家转移到商家，可作为通用的点对点支付工具。

## 💡 为何 Meridian Pay 是一个协议标准？

我们的核心创新在于“工厂模式”，这使得 Meridian Pay 成为了一个可被广泛采用的协议标准：

1. **无需许可的部署**: 任何项目（如 NFT 市场、自由职业平台）都可以拥有自己的 Meridian Pay 实例，作为其经济系统的支付层，而不是依赖于某个中心化服务。
2. **统一的接口**: 所有创建的实例都共享相同的、标准化的函数接口。这意味着钱包、前端和其他智能合约只需要集成一次，就可以与生态中任何一个 Meridian Pay 实例进行交互。
3. **高度的可组合性**: DApp 可以将 Meridian Pay 作为其“支付原语”，在自身的核心逻辑中安全地调用我们的合约来处理复杂的资金流，从而专注于自身业务创新。

## 📂 项目结构

```
meridian-pay/
├── Move.toml         # 项目清单文件
├── sources/
│   └── MeridianPay.move  # 核心合约代码
└── tests/
    └── meridianpay_core_tests.move # 集成测试代码
```

## 🛠️ 快速开始

在开始之前，请确保您已经安装了 [Aptos CLI](https://www.google.com/search?q=https://aptos.dev/cli-tools/aptos-cli/install-aptos-cli)。

### 1\. 克隆仓库

```bash
git clone https://github.com/YOUR_USERNAME/meridian-pay.git
cd meridian-pay
```

### 2\. 编译合约

```bash
aptos move compile
```

### 3\. 运行测试

我们提供了一套完整的测试用例来保证合约的正确性和安全性。

```bash
aptos move test
```

## 📘 使用方法 (核心流程)

### 1\. 部署一个新的协议实例

作为 DApp 管理员或协议发起人，您可以创建自己的支付协议实例。

```move
// 示例：在 Move 脚本或另一个合约中调用
use my_addr::meridian_pay::MeridianPay;

fun main(admin: &signer) {
    // 创建一个新的支付协议实例
    MeridianPay::create_protocol(admin);
}
```

### 2\. 发起一笔托管支付 (带兑换)

一个用户（买家）希望用 USDC 支付，但商家希望收到 USDT。

```move
// 示例：前端或用户脚本调用
use aptos_framework::object::Object;
use aptos_framework::fungible_asset::Metadata;
use my_addr::meridian_pay::MeridianPay;

fun pay(buyer: &signer) {
    let protocol_addr = MeridianPay::get_protocol_address(@ADMIN_ADDRESS);
    let merchant_addr = @MERCHANT_ADDRESS;

    // 假设已获取 USDC 和 USDT 的 Metadata Object
    let usdc_meta: Object<Metadata> = ...;
    let usdt_meta: Object<Metadata> = ...;

    MeridianPay::pay_and_escrow(
        buyer,
        protocol_addr,
        12345, // 订单ID
        merchant_addr,
        usdc_meta,      // 支付的代币
        100 * 1000000,  // 支付 100 USDC
        usdt_meta,      // 期望商家收到的代币
        99 * 1000000,   // 最小兑换数量
        0,              // 价格滑点限制 (sqrt_price_limit)
        1               // DEX 费率等级 (fee_tier)
    );
}
```

### 3\. 释放或退款

交易完成后，买家或商家可以释放资金。

```move
// 买家或商家调用
fun release(user: &signer) {
    let protocol_addr = MeridianPay::get_protocol_address(@ADMIN_ADDRESS);
    let order_id = 12345;
    MeridianPay::release(user, protocol_addr, order_id);
}
```

## 🌐 应用场景

* **NFT 和数字商品市场**
* **自由职业和零工经济平台**
* **C2C 二手商品交易**
* **DApp 内置支付和收款**
* **去中心化服务协议**

## 🤝 贡献

我们欢迎社区的贡献！如果您有任何想法、建议或发现漏洞，请随时提交 [Issues](https://www.google.com/search?q=https://github.com/YOUR_USERNAME/meridian-pay/issues) 或 [Pull Requests](https://www.google.com/search?q=https://github.com/YOUR_USERNAME/meridian-pay/pulls)。

## 📄 许可证

本项目采用 [MIT License](https://www.google.com/search?q=LICENSE) 开源。
