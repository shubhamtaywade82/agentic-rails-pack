class CsvExport
  def call(rows)
    lines = ["id,name"]
    rows.each { |row| lines << "#{row[:id]},#{row[:name]}" }
    lines.join("\n")
  end
end

class TsvExport
  def call(rows)
    lines = ["id\tname"]
    rows.each { |row| lines << "#{row[:id]}\t#{row[:name]}" }
    lines.join("\n")
  end
end
