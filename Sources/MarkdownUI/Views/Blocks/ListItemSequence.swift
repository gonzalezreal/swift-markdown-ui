import SwiftUI

struct ListItemSequence: View {
  private let items: [RawListItem]
  private let start: Int
  private let markerStyle: BlockStyle<ListMarkerConfiguration>
  private let markerWidth: CGFloat?
  private let measureMarkerWidth: Bool

  init(
    items: [RawListItem],
    start: Int = 1,
    markerStyle: BlockStyle<ListMarkerConfiguration>,
    markerWidth: CGFloat? = nil,
    measureMarkerWidth: Bool = false
  ) {
    self.items = items
    self.start = start
    self.markerStyle = markerStyle
    self.markerWidth = markerWidth
    self.measureMarkerWidth = measureMarkerWidth
  }

  var body: some View {
    BlockSequence(self.items) { index, item in
      ListItemView(
        item: item,
        number: self.start + index,
        markerStyle: self.markerStyle,
        markerWidth: self.markerWidth,
        measureMarkerWidth: self.measureMarkerWidth
      )
    }
    .labelStyle(.titleAndIcon)
  }
}
