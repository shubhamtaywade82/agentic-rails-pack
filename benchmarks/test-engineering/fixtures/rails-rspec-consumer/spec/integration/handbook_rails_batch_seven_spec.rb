require "rails_helper"
require "stringio"

RSpec.describe "Handbook Rails batch seven" do
  it "schedules a blob for asynchronous purge" do
    include ActiveJob::TestHelper

    blob = nil
    begin
      blob = ActiveStorage::Blob.create_and_upload!(
        io: StringIO.new("temporary payload"),
        filename: "temporary.txt",
        content_type: "text/plain"
      )

      expect do
        blob.purge_later
      end.to have_enqueued_job(ActiveStorage::PurgeJob).with(blob)
    ensure
      if blob
        begin
          blob.delete
        ensure
          blob.destroy! if blob.persisted?
        end
      end
    end
  end
end