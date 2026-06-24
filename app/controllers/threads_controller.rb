class ThreadsController < AuthenticatedController
  def index
    scope = current_user.messages.direction_incoming.recent_first
    @filter = params[:filter].presence_in(%w[needs_reply all]) || "needs_reply"
    scope = scope.needs_reply if @filter == "needs_reply"
    @messages = scope.limit(100)
  end

  def show
    @messages = current_user.messages
                            .where(thread_id: params[:thread_id])
                            .order(message_date: :asc)
    @incoming = @messages.select(&:direction_incoming?).last
    redirect_to(threads_path, alert: "Thread not found.") and return if @messages.empty?

    @draft = @incoming && current_user.drafts.where(message: @incoming).recent_first.first
  end
end
