import Foundation
import SwiftUI

/// Tracks an open `<u>` … `</u>` span while rendering a sequence of inlines.
///
/// Markdown has no underline syntax, so `<u>` is the conventional way to ask
/// for one. Unlike emphasis, it does not arrive as a node wrapping its
/// children: the parser hands over `<u>`, the content, and `</u>` as *sibling*
/// inline HTML nodes. The underline is therefore applied by toggling the
/// attributes that following inlines inherit, and restoring them when the
/// closing tag comes back around — which means the state belongs to whatever is
/// walking the sequence.
///
/// Two consequences, both matching what a browser does with the same markup:
/// an unclosed `<u>` underlines to the end of the paragraph, and a `</u>` with
/// nothing open is dropped.
struct UnderlineTagState {
  /// The attributes in effect before the open tag; `nil` when none is open.
  private var attributesBeforeTag: AttributeContainer?

  var isOpen: Bool { self.attributesBeforeTag != nil }

  /// Applies an opening or closing `<u>` to `attributes`.
  mutating func apply(isClosing: Bool, style: TextStyle, to attributes: inout AttributeContainer) {
    if isClosing {
      guard let saved = self.attributesBeforeTag else { return }   // nothing open — drop it
      attributes = saved
      self.attributesBeforeTag = nil
    } else {
      guard !self.isOpen else { return }   // already underlined; nesting adds nothing
      self.attributesBeforeTag = attributes
      style._collectAttributes(in: &attributes)
    }
  }
}
