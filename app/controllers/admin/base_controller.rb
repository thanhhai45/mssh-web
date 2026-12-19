module Admin
  # Password-protected. Set ADMIN_USER and ADMIN_PASSWORD; outside development
  # the app refuses to serve /admin until both are set.
  class BaseController < ApplicationController
    layout "admin"

    before_action :authenticate

    private

    def authenticate
      user = ENV["ADMIN_USER"].presence || (Rails.env.local? ? "admin" : nil)
      password = ENV["ADMIN_PASSWORD"].presence || (Rails.env.local? ? "mssh-admin" : nil)
      return head(:service_unavailable) unless user && password

      authenticate_or_request_with_http_basic("mssh admin") do |given_user, given_password|
        ActiveSupport::SecurityUtils.secure_compare(given_user, user) &
          ActiveSupport::SecurityUtils.secure_compare(given_password, password)
      end
    end

    def range_days
      @range_days ||= [ 7, 30, 90, 365 ].include?(params[:days].to_i) ? params[:days].to_i : 30
    end
    helper_method :range_days
  end
end
