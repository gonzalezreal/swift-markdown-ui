import Foundation
import SwiftUI

/// Tracks open HTML formatting tags — `<u>`, `<b>`, `<sup>`, … — while
/// rendering a sequence of inlines.
///
/// Unlike emphasis, these tags do not arrive as a node wrapping their
/// children: the parser hands over `<b>`, the content, and `</b>` as *sibling*
/// inline HTML nodes. Each tag is therefore applied by changing the attributes
/// that following inlines inherit, and taken back off when its closing tag
/// comes around — which means the state belongs to whatever is walking the
/// sequence.
///
/// Open tags form a stack, matching what a browser does with the same markup:
/// - an unclosed tag runs to the end of the paragraph;
/// - a closing tag with nothing matching open is dropped;
/// - a closing tag also closes any tags opened inside it and left open
///   (`<b>a <i>b</b> c` — "c" is neither bold nor italic).
///
/// Every other inline tag — `<span>`, `<a>`, a comment — is dropped and only
/// the text between the tags shows. Attributes are never looked at.
struct FormattingTagState {
  private var open: [(name: String, attributesBeforeTag: AttributeContainer)] = []

  var isOpen: Bool { !self.open.isEmpty }

  /// The theme style for a formatting tag, or `nil` if `name` isn't one.
  static func style(for name: String, in styles: InlineTextStyles) -> TextStyle? {
    switch name {
    case "u": return styles.underline
    case "b", "strong": return styles.strong
    case "i", "em": return styles.emphasis
    case "s", "del", "strike": return styles.strikethrough
    case "mark": return styles.mark
    case "kbd": return styles.code
    case "sup": return styles.superscriptStyle
    case "sub": return styles.subscriptStyle
    default: return nil
    }
  }

  /// Applies one inline HTML tag to `attributes`. Returns `false` for `<br>`,
  /// which the caller renders as a line break; every other tag is consumed.
  mutating func apply(_ tag: HTMLTag, styles: InlineTextStyles, to attributes: inout AttributeContainer) -> Bool {
    let name = tag.name.lowercased()
    if name == "br" { return false }
    guard let style = Self.style(for: name, in: styles), !tag.isSelfClosing else { return true }

    if tag.isClosing {
      guard let index = self.open.lastIndex(where: { $0.name == name }) else { return true }
      attributes = self.open[index].attributesBeforeTag
      self.open.removeSubrange(index...)
    } else {
      self.open.append((name, attributes))
      style._collectAttributes(in: &attributes)
    }
    return true
  }
}
