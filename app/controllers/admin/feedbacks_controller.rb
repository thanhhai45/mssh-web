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
      if feedback.update(params.expect(feedback: [ :status, :published ]))
        notice = if feedback.saved_change_to_published?
          feedback.published? ? "Now shown on the site." : "Taken off the site."
        else
          "Marked as #{feedback.status}."
        end
        redirect_back_or_to admin_feedbacks_path, notice: notice
      else
        redirect_back_or_to admin_feedbacks_path, alert: feedback.errors.full_messages.to_sentence
      end
    end

    def destroy
      Feedback.find(params[:id]).destroy!
      redirect_to admin_feedbacks_path, notice: "Feedback deleted."
    end
  end
end
