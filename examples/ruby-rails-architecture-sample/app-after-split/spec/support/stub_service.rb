require "socket"

# A real TCP server, so timeouts and headers are tested for real.
class StubService
  attr_reader :requests

  def initialize(status: 200, body: { status: "requested" }.to_json, delay: 0)
    @server = TCPServer.new("127.0.0.1", 0)
    @requests = []
    @thread = Thread.new do
      loop do
        client = @server.accept
        head = client.gets("\r\n\r\n")
        length = head[/content-length: (\d+)/i, 1].to_i
        @requests << { head:, body: client.read(length) }
        sleep delay
        client.write("HTTP/1.1 #{status} X\r\nContent-Type: application/json\r\n" \
                     "Content-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}")
        client.close
      rescue IOError, SystemCallError
        break if @server.closed?
      end
    end
  end

  def url = "http://127.0.0.1:#{@server.addr[1]}"

  def stop
    @thread.kill
    @server.close
  end
end
