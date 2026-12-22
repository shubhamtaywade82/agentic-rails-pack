class Export
  def call(rows) = [header, *rows.map { |row| line(row) }].compact.join("\n")

  private

  def header = nil

  def line(_row) = raise(NotImplementedError, "#{self.class} must implement #line")
end

class CsvExport < Export
  private

  def header = "id,name"

  def line(row) = "#{row[:id]},#{row[:name]}"
end

class TsvExport < Export
  private

  def header = "id\tname"

  def line(row) = "#{row[:id]}\t#{row[:name]}"
end
