class InsightsController < AuthenticatedController
  def show
    @insights = current_user.insights.order(period_start: :desc).limit(8)
    @this_week = current_user.insights.find_by(period_start: Date.current.beginning_of_week)
    @total_sent = current_user.insights.sum(:drafts_sent)
    @total_minutes = current_user.insights.sum(:time_saved_minutes)
    @total_hours = (@total_minutes / 60.0).round(1)
  end
end
