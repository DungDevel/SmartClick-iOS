import XCTest
@testable import SmartClickCore

final class AuthValidatorTests: XCTestCase {
    func testValidEmails() {
        XCTAssertTrue(AuthValidator.isValidEmail("test@example.com"))
        XCTAssertTrue(AuthValidator.isValidEmail("user.name+tag@sub.domain.org"))
        XCTAssertFalse(AuthValidator.isValidEmail("invalid-email"))
        XCTAssertFalse(AuthValidator.isValidEmail("test@.com"))
    }

    func testValidPasswords() {
        XCTAssertTrue(AuthValidator.isValidPassword("123456"))
        XCTAssertTrue(AuthValidator.isValidPassword("securepassword"))
        XCTAssertFalse(AuthValidator.isValidPassword("12345"))
    }
}
