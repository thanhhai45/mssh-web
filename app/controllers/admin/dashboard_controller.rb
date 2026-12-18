module Admin
  class DashboardController < BaseController
    def show
      @stats = Analytics.new(days: range_days)
      @releases = @stats.releases
    end

    def features
      @stats = Analytics.new(days: range_days)
      @features = @stats.features
    end
  end
end
