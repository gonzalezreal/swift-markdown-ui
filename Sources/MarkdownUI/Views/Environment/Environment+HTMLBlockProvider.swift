import SwiftUI

extension View {
  /// Sets the HTML block provider for the Markdown HTML blocks in a view hierarchy.
  /// - Parameter htmlBlockProvider: The HTML block provider to set. Use ``HTMLBlockProvider/default``
  ///                                or a custom HTML block provider that you define by creating a type
  ///                                that conforms to the ``HTMLBlockProvider`` protocol.
  /// - Returns: A view that uses the specified HTML block provider for itself and its child views.
  public func markdownHTMLBlockProvider<H: HTMLBlockProvider>(_ htmlBlockProvider: H) -> some View {
    self.environment(\.htmlBlockProvider, .init(htmlBlockProvider))
  }
}

extension EnvironmentValues {
  var htmlBlockProvider: AnyHTMLBlockProvider {
    get { self[HTMLBlockProviderKey.self] }
    set { self[HTMLBlockProviderKey.self] = newValue }
  }
}

private struct HTMLBlockProviderKey: EnvironmentKey {
  static let defaultValue: AnyHTMLBlockProvider = .init(.default)
}
