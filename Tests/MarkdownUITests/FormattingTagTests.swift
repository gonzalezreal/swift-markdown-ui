import SwiftUI
import XCTest

@testable import MarkdownUI

/// Inline HTML formatting tags — `<u>`, `<b>`, `<sup>`, … — arrive from the
/// parser as *sibling* inline HTML nodes rather than a node wrapping their
/// children, so each style is applied by changing inherited attributes as the
/// sequence is walked. `FormattingTagState` is that stack, shared by both
/// inline renderers.
final class FormattingTagStateTests: XCTestCase {
  private let styles = InlineTextStyles(theme: .basic)

  private func apply(_ tags: String..., to attributes: inout AttributeContainer,
                     state: inout FormattingTagState) {
    for tag in tags {
      XCTAssertTrue(state.apply(HTMLTag(tag)!, styles: self.styles, to: &attributes))
    }
  }

  func testOpeningTagStylesFollowingText() {
    var attributes = AttributeContainer()
    var state = FormattingTagState()

    self.apply("<u>", to: &attributes, state: &state)

    XCTAssertTrue(state.isOpen)
    XCTAssertEqual(Text.LineStyle.single, attributes.underlineStyle)
  }

  func testClosingTagRestoresTheAttributesFromBeforeTheTag() {
    var attributes = AttributeContainer()
    attributes.foregroundColor = .red   // inherited from an enclosing style
    var state = FormattingTagState()

    self.apply("<u>", "</u>", to: &attributes, state: &state)

    XCTAssertFalse(state.isOpen)
    XCTAssertNil(attributes.underlineStyle)
    XCTAssertEqual(.red, attributes.foregroundColor)   // and only the underline is taken back off
  }

  func testStrayClosingTagIsIgnored() {
    var attributes = AttributeContainer()
    attributes.underlineStyle = .single   // an underline that was already in effect
    var state = FormattingTagState()

    self.apply("</u>", to: &attributes, state: &state)

    XCTAssertFalse(state.isOpen)
    XCTAssertEqual(Text.LineStyle.single, attributes.underlineStyle)   // not clobbered
  }

  func testNestedSameTagsCloseOneAtATime() {
    var attributes = AttributeContainer()
    var state = FormattingTagState()

    self.apply("<u>", "<u>", "</u>", to: &attributes, state: &state)
    XCTAssertEqual(Text.LineStyle.single, attributes.underlineStyle)

    self.apply("</u>", to: &attributes, state: &state)
    XCTAssertFalse(state.isOpen)
    XCTAssertNil(attributes.underlineStyle)
  }

  func testClosingAnOuterTagClosesTheTagsLeftOpenInsideIt() {
    var attributes = AttributeContainer()
    var state = FormattingTagState()

    self.apply("<u>", "<s>", "</u>", to: &attributes, state: &state)

    XCTAssertFalse(state.isOpen)
    XCTAssertNil(attributes.underlineStyle)
    XCTAssertNil(attributes.strikethroughStyle)
  }

  func testAnUnclosedTagStaysOpen() {
    var attributes = AttributeContainer()
    var state = FormattingTagState()

    self.apply("<u>", to: &attributes, state: &state)

    // Nothing restores it: the underline runs to the end of the paragraph.
    XCTAssertTrue(state.isOpen)
    XCTAssertEqual(Text.LineStyle.single, attributes.underlineStyle)
  }

  func testUnknownAndSelfClosingTagsAreConsumedWithoutStyling() {
    var attributes = AttributeContainer()
    var state = FormattingTagState()

    self.apply("<span style=\"color:red\">", "<b/>", "</span>", to: &attributes, state: &state)

    XCTAssertFalse(state.isOpen)
    XCTAssertEqual(AttributeContainer(), attributes)
  }

  func testLineBreakIsLeftToTheCaller() {
    var attributes = AttributeContainer()
    var state = FormattingTagState()

    XCTAssertFalse(state.apply(HTMLTag("<br>")!, styles: self.styles, to: &attributes))
    XCTAssertFalse(state.apply(HTMLTag("<BR />")!, styles: self.styles, to: &attributes))
  }
}

/// End-to-end over the attributed-string renderer: real Markdown in, runs out.
/// This is the renderer that draws inlines nested inside another inline (the
/// emphasis wrapper below); a paragraph's top-level inlines go through
/// `TextInlineRenderer`, which produces a `Text` and is covered by the host
/// app's rendered-pixel test.
final class FormattingTagRenderingTests: XCTestCase {
  func testUnderlinesTaggedText() {
    let text = self.render("*Meet on <u>Friday</u> at noon.*")

    XCTAssertEqual("Meet on Friday at noon.", String(text.characters))
    XCTAssertEqual("Friday", self.text(in: text, where: { $0.underlineStyle != nil }))
  }

  func testTheTagsThemselvesAreNotRendered() {
    let text = self.render("*<u>Friday</u>*")

    XCTAssertEqual("Friday", String(text.characters))
  }

  func testUnclosedTagUnderlinesToTheEnd() {
    let text = self.render("*Meet on <u>Friday at noon.*")

    XCTAssertEqual("Meet on Friday at noon.", String(text.characters))
    XCTAssertEqual("Friday at noon.", self.text(in: text, where: { $0.underlineStyle != nil }))
  }

  func testStrayClosingTagIsDropped() {
    let text = self.render("*Meet on Friday</u> at noon.*")

    XCTAssertEqual("Meet on Friday at noon.", String(text.characters))
    XCTAssertNil(self.text(in: text, where: { $0.underlineStyle != nil }))
  }

  func testUnderlineComposesWithNestedEmphasis() {
    let text = self.render("*<u>Meet on **Friday**</u> at noon.*")

    // The bold run saves and restores attributes of its own; the underline has
    // to survive that round trip.
    XCTAssertEqual("Meet on Friday", self.text(in: text, where: { $0.underlineStyle != nil }))
  }

  func testTagsInsideCodeStayLiteral() {
    // Inside a code span `<u>` is content, not markup: the parser hands it over
    // as a `.code` node, so it never reaches the HTML branch.
    let text = self.render("*Write `<u>` to underline.*")

    XCTAssertEqual("Write <u> to underline.", String(text.characters))
    XCTAssertNil(self.text(in: text, where: { $0.underlineStyle != nil }))
  }

  func testBoldAndStrikeTagsUseTheThemeStyles() {
    let text = self.render("*a <b>bold</b> and <del>gone</del> b*")

    XCTAssertEqual("a bold and gone b", String(text.characters))
    XCTAssertEqual("gone", self.text(in: text, where: { $0.strikethroughStyle != nil }))
    let bold = self.text(in: text, where: {
      $0.swiftUI.font == .withProperties(.init(style: .italic, weight: .semibold))
    })
    XCTAssertEqual("bold", bold)
  }

  func testMarkHighlightsAndKbdUsesTheCodeStyle() {
    let text = self.render("*<mark>hot</mark> press <kbd>Esc</kbd> or `Esc`*")

    XCTAssertEqual("hot press Esc or Esc", String(text.characters))
    XCTAssertEqual("hot", self.text(in: text, where: { $0.backgroundColor != nil }))
    // `<kbd>` is drawn exactly like a code span.
    let runs = Array(text.runs)
    let kbd = runs.first { text[$0.range].characters.elementsEqual("Esc") }
    let code = runs.last { text[$0.range].characters.elementsEqual("Esc") }
    XCTAssertNotNil(kbd?.swiftUI.font)
    XCTAssertEqual(code?.swiftUI.font, kbd?.swiftUI.font)
    XCTAssertNotEqual(runs.first?.swiftUI.font, kbd?.swiftUI.font)
  }

  func testSuperscriptRisesAndSubscriptDrops() {
    let text = self.render("*x<sup>2</sup> H<sub>2</sub>O*")

    XCTAssertEqual("x2 H2O", String(text.characters))
    let offsets = text.runs.compactMap { run in
      run.baselineOffset.map { (String(text[run.range].characters), $0) }
    }
    XCTAssertEqual(2, offsets.count)
    XCTAssertEqual("2", offsets.first?.0)
    XCTAssertGreaterThan(offsets.first?.1 ?? 0, 0)
    XCTAssertLessThan(offsets.last?.1 ?? 0, 0)
  }

  func testOtherHTMLTagsAreDroppedAndTheirTextShows() {
    XCTAssertEqual("Friday", String(self.render("*<span class=\"x\">Friday</span>*").characters))
  }

  func testInlineCommentsAreHidden() {
    XCTAssertEqual("a  b", String(self.render("*a <!-- <b>note</b> --> b*").characters))
  }

  func testThemeCanOptOutOfUnderlining() {
    let text = self.render("*Meet on <u>Friday</u>.*", theme: Theme().underline { EmptyTextStyle() })

    // The tags are still consumed — only the styling is opted out of.
    XCTAssertEqual("Meet on Friday.", String(text.characters))
    XCTAssertNil(self.text(in: text, where: { $0.underlineStyle != nil }))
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
      textStyles: .init(theme: theme),
      softBreakMode: .space,
      attributes: {
        var attributes = AttributeContainer()
        attributes.fontProperties = FontProperties()
        return attributes
      }()
    )
  }

  /// The concatenated text of the runs matching `predicate`, or `nil` if none do.
  private func text(in text: AttributedString,
                    where predicate: (AttributedString.Runs.Run) -> Bool) -> String? {
    let matched = text.runs
      .filter(predicate)
      .map { String(text[$0.range].characters) }
      .joined()
    return matched.isEmpty ? nil : matched
  }
}
