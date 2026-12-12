module ApplicationHelper
  # ナビゲーションのリンク。今いるページは強調し、読み上げソフトにも伝える
  def nav_link(name, path, active: false)
    link_to name, path, class: [ "nav-link", ("active" if active) ], "aria-current": ("page" if active)
  end
end
