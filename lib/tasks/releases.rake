namespace :releases do
  desc "Copy new and changed mssh releases from GitHub into the database"
  task sync: :environment do
    added = ReleaseSync.run
    current = Release.current_by_os.map { |os, release| "#{os} #{release&.version || "none"}" }.join(", ")
    puts "[#{Time.current.iso8601}] releases:sync added: #{added.presence&.join(", ") || "nothing new"}; current: #{current}"
  end
end
