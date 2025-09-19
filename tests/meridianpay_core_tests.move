#[test_only]
module meridianpay_core::meridianpay_core_tests {
    use std::debug;
    use std::string::{utf8};

    #[test]
    fun test_function() {
        let a = 1;
        let b = 2;
        assert!(a + b == 3);
        debug::print(&utf8(b"Hello, world!"));
    }
}

