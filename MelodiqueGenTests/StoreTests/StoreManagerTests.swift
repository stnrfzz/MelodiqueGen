import Testing
@testable import MelodiqueGen

@Suite("StoreManager Tests")
struct StoreManagerTests {

    @Test("Initial state is not pro unlocked")
    func initialStateNotProUnlocked() async {
        let storeManager = StoreManager()
        #expect(storeManager.isProUnlocked == false)
    }

    @Test("Product ID is correct")
    func productIDIsCorrect() {
        #expect(StoreManager.proProductID == "com.melodiquegen.pro")
    }
}
