module Admin
  class FeedbacksController < BaseController
    def index
      @status = params[:status].presence_in(Feedback::STATUSES)
      scope = Feedback.with_attached_screenshots.newest_first
      @feedbacks = @status ? scope.where(status: @status) : scope
      @counts = Feedback.group(:status).count
      @average = Feedback.average(:rating)&.round(2)
    end

    def show
      @feedback = Feedback.find(params[:id])
      @feedback.update_column(:status, "read") if @feedback.status == "new"
    end

    def update
      feedback = Feedback.find(params[:id])
      feedback.update!(status: params.expect(feedback: [ :status ])[:status])
      redirect_back_or_to admin_feedbacks_path, notice: "Marked as #{feedback.status}."
    end

    def destroy
      Feedback.find(params[:id]).destroy!
      redirect_to admin_feedbacks_path, notice: "Feedback deleted."
    end
  end
end
