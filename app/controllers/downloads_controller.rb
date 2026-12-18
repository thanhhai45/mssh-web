# Every download button goes through here: count the click, then send the
# browser on to the file on GitHub. Works without JavaScript.
class DownloadsController < ApplicationController
  def show
    asset = ReleaseAsset.includes(:release).find(params[:id])
    unless bot?
      DownloadClick.create(
        release_asset: asset, version: asset.release.version, os: asset.os, arch: asset.arch,
        file_name: asset.file_name, visitor_id: visitor_id, visitor_os: visitor_os,
        source: params[:from].to_s.first(30).presence
      )
    end
    redirect_to asset.url, allow_other_host: true, status: :see_other
  end
end
