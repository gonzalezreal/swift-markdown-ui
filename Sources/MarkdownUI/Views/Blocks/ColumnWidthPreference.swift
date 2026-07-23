import SwiftUI

extension View {
  func readWidth(column: Int, enabled: Bool = true) -> some View {
    self.background {
      if enabled {
        GeometryReader { proxy in
          Color.clear.preference(key: ColumnWidthPreference.self, value: [column: proxy.size.width])
        }
      }
    }
  }

  func onColumnWidthChange(perform action: @escaping ([Int: CGFloat]) -> Void) -> some View {
    self.onPreferenceChange(ColumnWidthPreference.self, perform: action)
  }

  func stopColumnWidthPropagation() -> some View {
    // Widths belong to the closest numbered list; nested measurements must not invalidate ancestors.
    self.transformPreference(ColumnWidthPreference.self) { value in
      value = [:]
    }
  }
}

private struct ColumnWidthPreference: PreferenceKey {
  static let defaultValue: [Int: CGFloat] = [:]

  static func reduce(value: inout [Int: CGFloat], nextValue: () -> [Int: CGFloat]) {
    value.merge(nextValue(), uniquingKeysWith: max)
  }
}
