import Foundation

struct HTMLTag {
  let name: String
  /// Whether this is a closing tag (`</u>`) rather than an opening one (`<u>`).
  let isClosing: Bool
}

extension HTMLTag {
  private enum Constants {
    static let tagExpression = try! NSRegularExpression(pattern: "<(\\/?)([a-zA-Z0-9]+)[^>]*>")
  }

  init?(_ description: String) {
    guard
      let match = Constants.tagExpression.firstMatch(
        in: description,
        range: NSRange(description.startIndex..., in: description)
      ),
      let slashRange = Range(match.range(at: 1), in: description),
      let nameRange = Range(match.range(at: 2), in: description)
    else {
      return nil
    }

    self.name = String(description[nameRange])
    self.isClosing = !description[slashRange].isEmpty
  }
}
