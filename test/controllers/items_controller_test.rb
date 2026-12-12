require "test_helper"

class ItemsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @item = items(:umbrella_lost)
  end

  # この投稿を「自分が投稿したもの」として Cookie に入れる
  def own(item)
    jar = ActionDispatch::Request.new(Rails.application.env_config.deep_dup).cookie_jar
    jar.signed[:owned_item_ids] = [ item.id ]
    cookies[:owned_item_ids] = jar[:owned_item_ids]
  end

  test "root shows the list" do
    get root_url
    assert_response :success
    assert_select "h5", text: @item.title
    assert_select "h5", text: items(:old_wallet).title, count: 0
  end

  test "search by keyword" do
    get items_url, params: { q: "自転車" }
    assert_response :success
    assert_select "h5", text: "自転車の鍵"
    assert_select "h5", text: @item.title, count: 0
  end

  test "new presets the kind" do
    get new_item_url(kind: "found")
    assert_response :success
    assert_select "input[type=radio][value=found][checked]"
  end

  test "create with photo" do
    assert_difference("Item.count") do
      post items_url, params: { item: { kind: "found", title: "シルバーのペン", category: "文房具", place: "教室 3-1", occurred_on: Date.current, description: "キャップ付き", photo: fixture_file_upload("photo.png", "image/png") } }
    end
    item = Item.order(:created_at).last
    assert item.photo.attached?
    assert_redirected_to item_url(item)
  end

  test "the person who posted can edit right after posting" do
    post items_url, params: { item: { kind: "lost", title: "緑の筆箱", category: "文房具", place: "教室 2-1", occurred_on: Date.current } }
    item = Item.order(:created_at).last
    get edit_item_url(item)
    assert_response :success
    get item_url(item)
    assert_select "#item-actions .btn", text: "編集"
  end

  test "others cannot edit, delete or resolve" do
    get item_url(@item)
    assert_select "#item-actions .btn", count: 0

    get edit_item_url(@item)
    assert_redirected_to item_url(@item)
    patch item_url(@item), params: { item: { title: "いたずら" } }
    assert_redirected_to item_url(@item)
    assert_not_equal "いたずら", @item.reload.title
    assert_no_difference("Item.count") { delete item_url(@item) }
    patch resolve_item_url(@item)
    assert_not @item.reload.resolved?
  end

  test "invalid item is not created" do
    assert_no_difference("Item.count") do
      post items_url, params: { item: { kind: "lost", title: "", category: "傘", place: "", occurred_on: Date.current } }
    end
    assert_response 422
    assert_select ".alert-danger"
  end

  test "show, edit and update" do
    own(@item)
    get item_url(@item)
    assert_response :success
    get edit_item_url(@item)
    assert_response :success
    patch item_url(@item), params: { item: { title: "紺色の傘" } }
    assert_redirected_to item_url(@item)
    assert_equal "紺色の傘", @item.reload.title
  end

  test "destroy" do
    own(@item)
    assert_difference("Item.count", -1) do
      delete item_url(@item)
    end
    assert_redirected_to items_url
  end

  test "show lists match candidates" do
    get item_url(@item)
    assert_select "#matches h5", text: items(:umbrella_found).title
    assert_select "#matches h5", text: items(:key_found).title, count: 0
  end

  test "resolve marks the item as resolved" do
    own(@item)
    patch resolve_item_url(@item)
    assert_redirected_to item_url(@item)
    assert @item.reload.resolved?
  end
end
