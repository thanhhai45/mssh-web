module Admin
  class ReleasesController < BaseController
    before_action :set_release, only: %i[edit update destroy]

    def index
      @releases = Release.by_version
      @current = Release.current_by_os
    end

    def new
      @release = Release.new(released_on: Date.current, published: true)
      3.times { @release.assets.build }
    end

    def create
      @release = Release.new(release_params)
      if @release.save
        redirect_to admin_releases_path, notice: "Release #{@release.version} added."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      2.times { @release.assets.build }
    end

    def update
      if @release.update(release_params)
        redirect_to admin_releases_path, notice: "Release #{@release.version} saved."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @release.destroy!
      redirect_to admin_releases_path, notice: "Release #{@release.version} deleted."
    end

    private

    def set_release = @release = Release.find(params[:id])

    def release_params
      params.expect(release: [ :version, :released_on, :title, :summary, :notes, :published,
                               assets_attributes: [ [ :id, :os, :arch, :label, :note, :file_name, :size_mb, :position, :_destroy ] ] ])
    end
  end
end
