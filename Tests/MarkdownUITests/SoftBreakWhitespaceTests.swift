import SwiftUI
import XCTest

@testable import MarkdownUI

/// A line break drops the whitespace that follows it, so a wrapped source line
/// doesn't render indented. That is a *pending flag*, and it has to be spent on
/// the very next inline, whatever that is: only text can have leading
/// whitespace to drop, so an inline that isn't text spends it by existing. A
/// flag that survives one goes on to eat a space that belongs to the document,
/// several words later.
///
/// Note the two renderers arm the flag differently: here only `<br>` does,
/// while a soft break in `.lineBreak` mode arms it in the paragraph-level
/// renderer — which produces an opaque `Text` and is covered by the host app's
/// rendered-pixel test.
final class SoftBreakWhitespaceTests: XCTestCase {
  func testTheSkipAfterABreakIsSpentOnACodeSpan() {
    // The bug this pins: a code span renders text without going through the
    // text path, so the skip survived it and ate the space before "at".
    XCTAssertEqual("Meet on\nFriday at noon.", self.render("*Meet on<br>`Friday` at noon.*"))
  }

  func testABreakStillSkipsTheWhitespaceAfterIt() {
    // The behavior the flag exists for, unchanged.
    XCTAssertEqual("Meet on\nFriday at noon.", self.render("*Meet on<br> Friday at noon.*"))
  }

  func testTheSkipReachesInsideTheInlineThatFollowsTheBreak() {
    // Also unchanged: a container spends the skip on its own first text. A link
    // is the container used here because it is the one whose text may begin
    // with a space — `** Friday**` is not emphasis at all.
    XCTAssertEqual("Meet on\nFriday at noon.",
                   self.render("*Meet on<br>[ Friday](https://example.com) at noon.*"))
  }

  func testASoftBreakRendersAsALineBreakWithoutIndenting() {
    XCTAssertEqual("Meet on\nFriday at noon.", self.render("*Meet on\nFriday at noon.*"))
  }

  func testASoftBreakBeforeACodeSpanKeepsTheSpaceAfterIt() {
    XCTAssertEqual("Meet on\nFriday at noon.", self.render("*Meet on\n`Friday` at noon.*"))
  }

  // MARK: - Helpers

  /// The rendered characters of a paragraph holding a single emphasis inline,
  /// so the whole sequence is walked by one `AttributedStringInlineRenderer`.
  private func render(_ markdown: String) -> String {
    let blocks = MarkdownContent(markdown).blocks
    guard case .paragraph(let inlines) = blocks.first, inlines.count == 1,
          case .emphasis = inlines[0]
    else {
      XCTFail("expected a paragraph holding one emphasis inline, got \(blocks)")
      return ""
    }
    let theme = Theme.basic
    return String(
      inlines[0].renderAttributedString(
        baseURL: nil,
        textStyles: .init(
          code: theme.code, emphasis: theme.emphasis, strong: theme.strong,
          strikethrough: theme.strikethrough, underline: theme.underline, link: theme.link
        ),
        softBreakMode: .lineBreak,
        attributes: AttributeContainer()
      ).characters
    )
  }
}
