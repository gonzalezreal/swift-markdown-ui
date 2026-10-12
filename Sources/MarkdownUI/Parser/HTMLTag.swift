import Foundation

struct HTMLTag {
  let name: String
  /// Whether this is a closing tag (`</u>`) rather than an opening one (`<u>`).
  let isClosing: Bool
  /// Whether this is a self-closing tag (`<br/>`), which opens nothing.
  let isSelfClosing: Bool
}

extension HTMLTag {
  private enum Constants {
    // Anchored: an inline HTML node is exactly one tag, and a comment that
    // merely *contains* a tag (`<!-- <b> -->`) must not be read as that tag.
    static let tagExpression = try! NSRegularExpression(pattern: "^<(\\/?)([a-zA-Z][a-zA-Z0-9]*)\\b[^>]*?(\\/?)>$")
  }

  init?(_ description: String) {
    guard
      let match = Constants.tagExpression.firstMatch(
        in: description,
        range: NSRange(description.startIndex..., in: description)
      ),
      let slashRange = Range(match.range(at: 1), in: description),
      let nameRange = Range(match.range(at: 2), in: description),
      let selfClosingRange = Range(match.range(at: 3), in: description)
    else {
      return nil
    }

    self.name = String(description[nameRange])
    self.isClosing = !description[slashRange].isEmpty
    self.isSelfClosing = !description[selfClosingRange].isEmpty
  }
}
