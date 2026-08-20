import SwiftUI
import XCTest

@testable import MarkdownUI

/// Markdown has no underline syntax, so `<u>` is the conventional way to ask
/// for one. The parser hands the tags over as *sibling* inline HTML nodes
/// rather than a node wrapping its children, so the underline is applied by
/// toggling inherited attributes as the sequence is walked — `UnderlineTagState`
/// is that toggle, shared by both inline renderers.
final class UnderlineTagStateTests: XCTestCase {
  private let style = UnderlineStyle(.single)

  func testOpeningTagUnderlinesFollowingText() {
    var attributes = AttributeContainer()
    var state = UnderlineTagState()

    state.apply(isClosing: false, style: self.style, to: &attributes)

    XCTAssertTrue(state.isOpen)
    XCTAssertEqual(Text.LineStyle.single, attributes.underlineStyle)
  }

  func testClosingTagRestoresTheAttributesFromBeforeTheTag() {
    var attributes = AttributeContainer()
    attributes.foregroundColor = .red   // inherited from an enclosing style
    var state = UnderlineTagState()

    state.apply(isClosing: false, style: self.style, to: &attributes)
    state.apply(isClosing: true, style: self.style, to: &attributes)

    XCTAssertFalse(state.isOpen)
    XCTAssertNil(attributes.underlineStyle)
    XCTAssertEqual(.red, attributes.foregroundColor)   // and only the underline is taken back off
  }

  func testStrayClosingTagIsIgnored() {
    var attributes = AttributeContainer()
    attributes.underlineStyle = .single   // an underline that was already in effect
    var state = UnderlineTagState()

    state.apply(isClosing: true, style: self.style, to: &attributes)

    XCTAssertFalse(state.isOpen)
    XCTAssertEqual(Text.LineStyle.single, attributes.underlineStyle)   // not clobbered
  }

  func testNestedOpeningTagsCloseWithTheFirstClosingTag() {
    var attributes = AttributeContainer()
    var state = UnderlineTagState()

    state.apply(isClosing: false, style: self.style, to: &attributes)
    state.apply(isClosing: false, style: self.style, to: &attributes)
    state.apply(isClosing: true, style: self.style, to: &attributes)

    XCTAssertFalse(state.isOpen)
    XCTAssertNil(attributes.underlineStyle)
  }

  func testAnUnclosedTagStaysOpen() {
    var attributes = AttributeContainer()
    var state = UnderlineTagState()

    state.apply(isClosing: false, style: self.style, to: &attributes)

    // Nothing restores it: the underline runs to the end of the paragraph.
    XCTAssertTrue(state.isOpen)
    XCTAssertEqual(Text.LineStyle.single, attributes.underlineStyle)
  }

  func testAnEmptyStyleConsumesTheTagsWithoutUnderlining() {
    var attributes = AttributeContainer()
    var state = UnderlineTagState()

    state.apply(isClosing: false, style: EmptyTextStyle(), to: &attributes)

    XCTAssertTrue(state.isOpen)
    XCTAssertNil(attributes.underlineStyle)
  }
}

/// End-to-end over the attributed-string renderer: real Markdown in, runs out.
/// This is the renderer that draws inlines nested inside another inline (the
/// emphasis wrapper below); a paragraph's top-level inlines go through
/// `TextInlineRenderer`, which produces a `Text` and is covered by the host
/// app's rendered-pixel test.
final class UnderlineRenderingTests: XCTestCase {
  func testUnderlinesTaggedText() {
    let text = self.render("*Meet on <u>Friday</u> at noon.*")

    XCTAssertEqual("Meet on Friday at noon.", String(text.characters))
    XCTAssertEqual("Friday", self.underlinedText(text))
  }

  func testTheTagsThemselvesAreNotRendered() {
    let text = self.render("*<u>Friday</u>*")

    XCTAssertEqual("Friday", String(text.characters))
  }

  func testUnclosedTagUnderlinesToTheEnd() {
    let text = self.render("*Meet on <u>Friday at noon.*")

    XCTAssertEqual("Meet on Friday at noon.", String(text.characters))
    XCTAssertEqual("Friday at noon.", self.underlinedText(text))
  }

  func testStrayClosingTagIsDropped() {
    let text = self.render("*Meet on Friday</u> at noon.*")

    XCTAssertEqual("Meet on Friday at noon.", String(text.characters))
    XCTAssertNil(self.underlinedText(text))
  }

  func testUnderlineComposesWithNestedEmphasis() {
    let text = self.render("*<u>Meet on **Friday**</u> at noon.*")

    // The bold run saves and restores attributes of its own; the underline has
    // to survive that round trip.
    XCTAssertEqual("Meet on Friday", self.underlinedText(text))
  }

  func testTagsInsideCodeStayLiteral() {
    // Inside a code span `<u>` is content, not markup: the parser hands it over
    // as a `.code` node, so it never reaches the HTML branch.
    let text = self.render("*Write `<u>` to underline.*")

    XCTAssertEqual("Write <u> to underline.", String(text.characters))
    XCTAssertNil(self.underlinedText(text))
  }

  func testOtherHTMLTagsStillRenderAsLiteralText() {
    XCTAssertEqual("<span>Friday</span>", String(self.render("*<span>Friday</span>*").characters))
  }

  func testThemeCanOptOutOfUnderlining() {
    let text = self.render("*Meet on <u>Friday</u>.*", theme: Theme().underline { EmptyTextStyle() })

    // The tags are still consumed — only the styling is opted out of.
    XCTAssertEqual("Meet on Friday.", String(text.characters))
    XCTAssertNil(self.underlinedText(text))
  }

  // MARK: - Helpers

  /// Renders a paragraph made of a single emphasis inline, so the whole
  /// sequence is walked by one `AttributedStringInlineRenderer`.
  private func render(_ markdown: String, theme: Theme = .basic) -> AttributedString {
    let blocks = MarkdownContent(markdown).blocks
    guard case .paragraph(let inlines) = blocks.first, inlines.count == 1,
          case .emphasis = inlines[0]
    else {
      XCTFail("expected a paragraph holding one emphasis inline, got \(blocks)")
      return AttributedString()
    }
    return inlines[0].renderAttributedString(
      baseURL: nil,
      textStyles: .init(
        code: theme.code,
        emphasis: theme.emphasis,
        strong: theme.strong,
        strikethrough: theme.strikethrough,
        underline: theme.underline,
        link: theme.link
      ),
      softBreakMode: .space,
      attributes: AttributeContainer()
    )
  }

  /// The concatenated underlined text, or `nil` if nothing is underlined.
  private func underlinedText(_ text: AttributedString) -> String? {
    let underlined = text.runs
      .filter { $0.underlineStyle != nil }
      .map { String(text[$0.range].characters) }
      .joined()
    return underlined.isEmpty ? nil : underlined
  }
}
