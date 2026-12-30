require "timeout"

RSpec.describe 'concurrent operation' do
  it 'allows both workers to reach the critical section before release' do
    ready = Queue.new
    release = Queue.new
    results = Queue.new

    workers = 2.times.map do |index|
      Thread.new do
        ready << index
        release.pop
        results << index * 2
      end
    end

    begin
      reached = 2.times.map do
        Timeout.timeout(2) { ready.pop }
      end
      expect(reached).to contain_exactly(0, 1)

      2.times { release << true }
      values = 2.times.map { Timeout.timeout(2) { results.pop } }
      workers.each(&:value) # surface exceptions raised inside worker threads
      expect(values).to contain_exactly(0, 2)
    ensure
      workers.each { |worker| worker.kill if worker.alive? }
      workers.each(&:join)
    end
  end
end
