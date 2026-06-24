module NavigationHelper
  NAV_ITEMS = [
    { label: "Today",    path: :today_path },
    { label: "Threads",  path: :threads_path },
    { label: "Voice",    path: :voice_path },
    { label: "Insights", path: :insights_path }
  ].freeze

  def nav_link(label, path)
    active = current_page?(path)
    classes = [ "px-3 py-1.5 rounded-lg text-sm font-medium transition-colors" ]
    classes << if active
      "text-ink bg-surface-2"
    else
      "text-muted hover:text-ink"
    end
    link_to label, path, class: classes.join(" ")
  end
end
