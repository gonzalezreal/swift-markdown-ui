import SwiftUI

struct HTMLBlockView: View {
  @Environment(\.htmlBlockProvider) private var htmlBlockProvider
  @Environment(\.baseURL) private var baseURL

  private let content: String

  init(content: String) {
    self.content = content
  }

  var body: some View {
    self.htmlBlockProvider.makeHTMLBlock(html: self.content, baseURL: self.baseURL)
  }
}
