class FeedbacksController < ApplicationController
  rate_limit to: 5, within: 10.minutes, only: :create, with: -> { redirect_to new_feedback_path, alert: "Too many messages in a short time — please try again in a few minutes." }

  def new
    track_page_view("feedback")
    @feedback = Feedback.new(rating: 5, category: "praise")
  end

  def create
    @feedback = Feedback.new(feedback_params)
    # Honeypot: a field people never see. Bots fill it in.
    return redirect_to(feedback_thanks_path) if params[:website].present?

    if @feedback.save
      redirect_to feedback_thanks_path
    else
      render :new, status: :unprocessable_entity
    end
  end

  def thanks; end

  private

  def feedback_params
    params.expect(feedback: [ :name, :email, :rating, :category, :message, :os, :app_version, screenshots: [] ])
  end
end
