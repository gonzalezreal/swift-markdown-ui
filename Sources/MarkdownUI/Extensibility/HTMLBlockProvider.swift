import SwiftUI

/// A type that provides a view that renders raw HTML blocks in a Markdown view.
///
/// To configure the current HTML block provider for a view hierarchy, use the
/// `markdownHTMLBlockProvider(_:)` modifier.
///
/// The following example shows a custom HTML block provider that renders video tags:
///
/// ```swift
/// struct VideoHTMLBlockProvider: HTMLBlockProvider {
///   func makeHTMLBlock(html: String, baseURL: URL?) -> some View {
///     if let videoURL = extractVideoURL(from: html) {
///       VideoPlayer(player: AVPlayer(url: videoURL))
///     } else {
///       Text(html)
///     }
///   }
/// }
///
/// Markdown(htmlContent)
///   .markdownHTMLBlockProvider(VideoHTMLBlockProvider())
/// ```
public protocol HTMLBlockProvider {
  /// A view that renders an HTML block.
  associatedtype Body: View

  /// Creates a view that renders the given HTML content.
  ///
  /// The ``Markdown`` views in a view hierarchy where this provider is the current HTML block provider
  /// will call this method for each HTML block in their contents.
  ///
  /// - Parameters:
  ///   - html: The raw HTML content to render.
  ///   - baseURL: The base URL used to resolve relative URLs in the Markdown content.
  @ViewBuilder func makeHTMLBlock(html: String, baseURL: URL?) -> Body
}

/// An HTML block provider that renders HTML as plain text in a paragraph.
///
/// Use the `markdownHTMLBlockProvider(_:)` modifier to configure this HTML block provider
/// for a view hierarchy.
public struct DefaultHTMLBlockProvider: HTMLBlockProvider {
  /// Creates a default HTML block provider.
  public init() {}

  public func makeHTMLBlock(html: String, baseURL: URL?) -> some View {
    Text(html)
  }
}

extension HTMLBlockProvider where Self == DefaultHTMLBlockProvider {
  /// An HTML block provider that renders HTML as plain text.
  public static var `default`: Self {
    DefaultHTMLBlockProvider()
  }
}

struct AnyHTMLBlockProvider: HTMLBlockProvider {
  private let _makeHTMLBlock: (String, URL?) -> AnyView

  init<H: HTMLBlockProvider>(_ htmlBlockProvider: H) {
    self._makeHTMLBlock = { html, baseURL in
      AnyView(htmlBlockProvider.makeHTMLBlock(html: html, baseURL: baseURL))
    }
  }

  func makeHTMLBlock(html: String, baseURL: URL?) -> some View {
    self._makeHTMLBlock(html, baseURL)
  }
}
