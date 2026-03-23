require "rufus-scheduler"

# Prevent double-scheduling in multi-process servers (Puma, Unicorn)
# Only one worker should run the scheduler
if defined?(Rails::Server) || defined?(Puma) && Puma.respond_to?(:stats)
  scheduler = Rufus::Scheduler.new

  scheduler.every "1d" do
    SyncEmpireFlippersToDb.call
  end

  scheduler.every "1d" do
    SyncDbToHubspot.call
  end
end
