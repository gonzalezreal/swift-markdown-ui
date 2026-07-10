import SwiftUI
import XCTest

@testable import MarkdownUI

final class BlockSequenceTests: XCTestCase {
  func testAcceptsNonHashableElements() {
    // Compile-time regression test: block identity must not require recursively hashing its value.
    struct Element {
      let value: String
    }

    _ = BlockSequence([Element(value: "A"), Element(value: "B")]) { _, element in
      Text(element.value)
    }
  }
}
