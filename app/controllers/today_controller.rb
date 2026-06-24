class TodayController < AuthenticatedController
  # The signature screen: one calm card at a time. We surface the drafts that
  # are ready for the user to review and send.
  def show
    @queue = current_user.drafts
                         .where(status: %w[pending saved])
                         .includes(:message)
                         .order(created_at: :asc)
    @current = @queue.first
    @remaining = @queue.size
    @account = current_user.email_account
  end
end
