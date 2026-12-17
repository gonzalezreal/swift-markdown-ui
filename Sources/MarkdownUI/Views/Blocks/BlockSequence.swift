import SwiftUI

struct BlockSequence<Data, Content>: View
where
  Data: Sequence,
  Data.Element: Hashable,
  Content: View
{
  @Environment(\.multilineTextAlignment) private var textAlignment
  @Environment(\.tightSpacingEnabled) private var tightSpacingEnabled

  @State private var blockMargins: [Int: BlockMargin] = [:]

  private let data: [Indexed<Data.Element>]
  private let content: (Int, Data.Element) -> Content

  init(
    _ data: Data,
    @ViewBuilder content: @escaping (_ index: Int, _ element: Data.Element) -> Content
  ) {
    self.data = data.indexed()
    self.content = content
  }

  var body: some View {
    VStack(alignment: self.textAlignment.alignment.horizontal, spacing: 0) {
      ForEach(self.data, id: \.index) { element in
        self.content(element.index, element.value)
          .onPreferenceChange(BlockMarginsPreference.self) { value in
            self.blockMargins[element.index] = value
            KnownBlockMargins.byKind[Self.kind(of: element.value)] = value
          }
          .padding(.top, self.topPaddingLength(for: element))
      }
    }
  }

  private func topPaddingLength(for element: Indexed<Data.Element>) -> CGFloat? {
    guard element.index > 0 else {
      return 0
    }

    let topSpacing = self.margin(for: element)?.top
    let predecessor = self.data[element.index - 1]
    let predecessorBottomSpacing =
      self.tightSpacingEnabled ? 0 : self.margin(for: predecessor)?.bottom

    return [topSpacing, predecessorBottomSpacing]
      .compactMap { $0 }
      .max()
  }
}

extension BlockSequence {
  /// A block's margins arrive through a preference, a layout after the block first shows. Until they do, a block
  /// takes the margins last seen on a block of its kind, so a block added while a reply streams doesn't show
  /// without its margins for a frame and then jump.
  private func margin(for element: Indexed<Data.Element>) -> BlockMargin? {
    self.blockMargins[element.index] ?? KnownBlockMargins.byKind[Self.kind(of: element.value)]
  }

  private static func kind(of value: Data.Element) -> String {
    guard let block = value as? BlockNode else { return String(describing: Data.Element.self) }
    switch block {
    case .blockquote: return "blockquote"
    case .bulletedList: return "bulletedList"
    case .numberedList: return "numberedList"
    case .taskList: return "taskList"
    case .codeBlock: return "codeBlock"
    case .htmlBlock: return "htmlBlock"
    case .paragraph: return "paragraph"
    case .heading(let level, _): return "heading\(level)"
    case .table: return "table"
    case .thematicBreak: return "thematicBreak"
    }
  }
}

/// The margins last seen on each kind of block (see `BlockSequence.margin(for:)`).
private enum KnownBlockMargins {
  static var byKind: [String: BlockMargin] = [:]
}

extension BlockSequence where Data == [BlockNode], Content == BlockNode {
  init(_ blocks: [BlockNode]) {
    self.init(blocks) { $1 }
  }
}

extension TextAlignment {
  fileprivate var alignment: Alignment {
    switch self {
    case .leading:
      return .leading
    case .center:
      return .center
    case .trailing:
      return .trailing
    }
  }
}
