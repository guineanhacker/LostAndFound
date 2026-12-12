class ItemsController < ApplicationController
  # 自分が投稿したもののIDを、改ざんできない（署名付きの）Cookie に覚えておく
  OWNED_COOKIE = :owned_item_ids
  OWNED_LIMIT = 100

  before_action :set_item, only: %i[ show edit update destroy resolve ]
  before_action :require_owner, only: %i[ edit update destroy resolve ]
  helper_method :owner?

  def index
    @items = Item.search(params).with_attached_photo.order(occurred_on: :desc, created_at: :desc)
  end

  def show
    @matches = @item.matches
  end

  def new
    @item = Item.new(kind: params[:kind].presence_in(Item::KINDS.keys) || "lost", occurred_on: Date.current)
  end

  def edit
  end

  def create
    @item = Item.new(item_params)
    if @item.save
      remember_owner(@item)
      redirect_to @item, notice: "登録しました。下の「マッチング候補」も確認してください。"
    else
      render :new, status: 422
    end
  end

  def update
    if @item.update(item_params)
      redirect_to @item, notice: "更新しました。"
    else
      render :edit, status: 422
    end
  end

  def destroy
    @item.destroy!
    redirect_to items_path, notice: "削除しました。", status: :see_other
  end

  def resolve
    @item.update!(resolved: true)
    redirect_to @item, notice: "解決済みにしました。見つかってよかったです！"
  end

  private

    def set_item
      @item = Item.find(params.expect(:id))
    end

    def owned_ids
      Array(cookies.signed[OWNED_COOKIE])
    end

    def owner?(item)
      owned_ids.include?(item.id)
    end

    def remember_owner(item)
      cookies.permanent.signed[OWNED_COOKIE] = {
        value: (owned_ids + [ item.id ]).last(OWNED_LIMIT), httponly: true, same_site: :lax
      }
    end

    # 編集・削除・解決は、投稿した人（同じブラウザ）だけができる
    def require_owner
      return if owner?(@item)

      redirect_to @item, alert: "この投稿を変更できるのは、投稿した人（投稿したときと同じブラウザ）だけです。"
    end

    def item_params
      params.expect(item: [ :kind, :title, :category, :place, :occurred_on, :description, :photo ])
    end
end
