module ItemsHelper
  # 一覧ではスマホで撮った大きな写真をそのまま読み込まないよう、縮小した画像を使う
  PHOTO_SIZES = { card: { resize_to_fill: [ 600, 360 ] }, large: { resize_to_limit: [ 1200, 1200 ] } }.freeze

  def photo_for(item, size)
    item.photo.variable? ? item.photo.variant(PHOTO_SIZES.fetch(size)) : item.photo
  end

  def item_badges(item)
    safe_join([
      tag.span(item.kind_label, class: "badge #{item.lost? ? 'bg-warning text-dark' : 'bg-success'}"),
      tag.span(item.category, class: "badge bg-secondary"),
      (tag.span("解決済み", class: "badge bg-dark") if item.resolved?)
    ].compact, " ")
  end
end
