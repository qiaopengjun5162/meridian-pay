const abis = {
  address: "0x749bbd32e33e16897e282482c300db394c3c7d76521ca4a63c2d646e0649f311",
  name: "MeridianPay",
  friends: [],
  exposed_functions: [
    {
      name: "refund",
      visibility: "public",
      is_entry: true,
      is_view: false,
      generic_type_params: [],
      params: ["&signer", "address", "u64"],
      return: [],
    },
    {
      name: "create_protocol",
      visibility: "public",
      is_entry: true,
      is_view: false,
      generic_type_params: [],
      params: ["&signer"],
      return: [],
    },
    {
      name: "get_order",
      visibility: "public",
      is_entry: false,
      is_view: true,
      generic_type_params: [],
      params: ["address", "u64"],
      return: [
        "0x1::option::Option<0x749bbd32e33e16897e282482c300db394c3c7d76521ca4a63c2d646e0649f311::MeridianPay::OrderView>",
      ],
    },
    {
      name: "get_protocol_address",
      visibility: "public",
      is_entry: false,
      is_view: true,
      generic_type_params: [],
      params: ["address"],
      return: ["address"],
    },
    {
      name: "non_escrow_pay",
      visibility: "public",
      is_entry: true,
      is_view: false,
      generic_type_params: [],
      params: [
        "&signer",
        "address",
        "0x1::object::Object<0x1::fungible_asset::Metadata>",
        "u64",
      ],
      return: [],
    },
    {
      name: "pay_and_escrow",
      visibility: "public",
      is_entry: true,
      is_view: false,
      generic_type_params: [],
      params: [
        "&signer",
        "address",
        "u64",
        "address",
        "0x1::object::Object<0x1::fungible_asset::Metadata>",
        "u64",
        "0x1::object::Object<0x1::fungible_asset::Metadata>",
        "u64",
        "u128",
        "u8",
      ],
      return: [],
    },
    {
      name: "release",
      visibility: "public",
      is_entry: true,
      is_view: false,
      generic_type_params: [],
      params: ["&signer", "address", "u64"],
      return: [],
    },
  ],
  structs: [
    {
      name: "NonEscrowPaymentCompleted",
      is_native: false,
      is_event: true,
      abilities: ["drop", "store"],
      generic_type_params: [],
      fields: [
        {
          name: "buyer",
          type: "address",
        },
        {
          name: "merchant",
          type: "address",
        },
        {
          name: "token_type",
          type: "0x1::object::Object<0x1::fungible_asset::Metadata>",
        },
        {
          name: "amount",
          type: "u64",
        },
      ],
    },
    {
      name: "Order",
      is_native: false,
      is_event: false,
      abilities: ["store", "key"],
      generic_type_params: [],
      fields: [
        {
          name: "order_id",
          type: "u64",
        },
        {
          name: "merchant_address",
          type: "address",
        },
        {
          name: "buyer_address",
          type: "address",
        },
        {
          name: "escrowed_asset_metadata",
          type: "0x1::object::Object<0x1::fungible_asset::Metadata>",
        },
        {
          name: "escrowed_amount",
          type: "u64",
        },
        {
          name: "is_completed",
          type: "bool",
        },
      ],
    },
    {
      name: "OrderCreated",
      is_native: false,
      is_event: true,
      abilities: ["drop", "store"],
      generic_type_params: [],
      fields: [
        {
          name: "order_id",
          type: "u64",
        },
        {
          name: "buyer",
          type: "address",
        },
        {
          name: "merchant",
          type: "address",
        },
        {
          name: "token_type",
          type: "0x1::object::Object<0x1::fungible_asset::Metadata>",
        },
        {
          name: "amount",
          type: "u64",
        },
      ],
    },
    {
      name: "OrderRefunded",
      is_native: false,
      is_event: true,
      abilities: ["drop", "store"],
      generic_type_params: [],
      fields: [
        {
          name: "order_id",
          type: "u64",
        },
        {
          name: "buyer",
          type: "address",
        },
        {
          name: "merchant",
          type: "address",
        },
        {
          name: "token_type",
          type: "0x1::object::Object<0x1::fungible_asset::Metadata>",
        },
        {
          name: "amount",
          type: "u64",
        },
      ],
    },
    {
      name: "OrderReleased",
      is_native: false,
      is_event: true,
      abilities: ["drop", "store"],
      generic_type_params: [],
      fields: [
        {
          name: "order_id",
          type: "u64",
        },
        {
          name: "buyer",
          type: "address",
        },
        {
          name: "merchant",
          type: "address",
        },
        {
          name: "token_type",
          type: "0x1::object::Object<0x1::fungible_asset::Metadata>",
        },
        {
          name: "amount",
          type: "u64",
        },
      ],
    },
    {
      name: "OrderView",
      is_native: false,
      is_event: false,
      abilities: ["copy", "drop", "store"],
      generic_type_params: [],
      fields: [
        {
          name: "order_id",
          type: "u64",
        },
        {
          name: "merchant_address",
          type: "address",
        },
        {
          name: "buyer_address",
          type: "address",
        },
        {
          name: "escrowed_asset_metadata",
          type: "0x1::object::Object<0x1::fungible_asset::Metadata>",
        },
        {
          name: "escrowed_amount",
          type: "u64",
        },
        {
          name: "is_completed",
          type: "bool",
        },
      ],
    },
    {
      name: "Orders",
      is_native: false,
      is_event: false,
      abilities: ["store", "key"],
      generic_type_params: [],
      fields: [
        {
          name: "orders",
          type: "0x1::table::Table<u64, 0x749bbd32e33e16897e282482c300db394c3c7d76521ca4a63c2d646e0649f311::MeridianPay::Order>",
        },
        {
          name: "transfer_ref",
          type: "0x1::fungible_asset::TransferRef",
        },
      ],
    },
  ],
};
