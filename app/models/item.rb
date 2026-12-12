class Item < ApplicationRecord
  KINDS = { "lost" => "探しています", "found" => "拾いました" }.freeze
  CATEGORIES = %w[財布・カード 鍵 スマホ・電子機器 文房具 衣類・帽子 傘 水筒・弁当箱 教科書・ノート その他].freeze
  PHOTO_TYPES = %w[image/jpeg image/png image/gif image/webp].freeze

  has_one_attached :photo

  validates :kind, inclusion: { in: KINDS.keys }
  validates :title, presence: true, length: { maximum: 50 }
  validates :category, inclusion: { in: CATEGORIES }
  validates :place, presence: true, length: { maximum: 50 }
  validates :occurred_on, presence: true
  validates :description, length: { maximum: 500 }
  validate :photo_must_be_image
  validate :occurred_on_cannot_be_in_future

  scope :unresolved, -> { where(resolved: false) }

  def self.search(params)
    items = all
    items = items.unresolved unless params[:show_resolved] == "1"
    items = items.where(kind: params[:kind]) if KINDS.key?(params[:kind])
    items = items.where(category: params[:category]) if CATEGORIES.include?(params[:category])
    if params[:q].present?
      q = "%#{sanitize_sql_like(params[:q])}%"
      items = items.where("title LIKE :q OR description LIKE :q OR place LIKE :q", q: q)
    end
    items
  end

  def kind_label = KINDS[kind]
  def lost? = kind == "lost"

  MATCH_DAYS = 14

  def opposite_kind = lost? ? "found" : "lost"

  # 反対側（探している ⇔ 拾った）の未解決の投稿のうち、種類が同じで日付が近いものを似ている順に返す
  def matches(limit: 6)
    return [] if resolved?

    Item.unresolved
        .where(kind: opposite_kind, category: category)
        .where(occurred_on: (occurred_on - MATCH_DAYS)..(occurred_on + MATCH_DAYS))
        .with_attached_photo.to_a
        .sort_by { |other| -match_percent(other) }
        .first(limit)
  end

  # 品名・特徴の文字の似ている度合い、場所の一致、日付の近さから点数を付ける（0〜100）
  def match_percent(other)
    score = similarity(title, other.title) * 60 + similarity(description, other.description) * 20
    score += 20 if place.include?(other.place) || other.place.include?(place)
    score -= (other.occurred_on - occurred_on).abs.to_i
    score.round.clamp(0, 100)
  end

  private

    # まだ来ていない日になくしたり拾ったりはできないので、未来の日付ははじく
    def occurred_on_cannot_be_in_future
      errors.add(:occurred_on, "に未来の日付は入れられません") if occurred_on.present? && occurred_on > Date.current
    end

    def photo_must_be_image
      return unless photo.attached?

      errors.add(:photo, "は JPEG・PNG・GIF・WebP の画像にしてください") unless photo.content_type.in?(PHOTO_TYPES)
      errors.add(:photo, "は 5MB 以下にしてください") if photo.blob.byte_size > 5.megabytes
    end

    def similarity(a, b)
      x = bigrams(a)
      y = bigrams(b)
      return 0.0 if x.empty? || y.empty?

      (x & y).size.to_f / (x | y).size
    end

    # 日本語でも使えるよう、隣り合う2文字ずつの組で比べる
    def bigrams(text)
      text.to_s.gsub(/\s+/, "").chars.each_cons(2).map(&:join).to_set
    end
end
