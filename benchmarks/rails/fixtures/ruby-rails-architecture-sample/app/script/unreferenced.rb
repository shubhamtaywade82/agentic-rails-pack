#!/usr/bin/env ruby
# Lists classes whose name appears in no other file. These are candidates to look at,
# never a delete list: see the notes under it.
#
#   ruby script/unreferenced.rb app/services
class Unreferenced
  SEARCHED = "{app,lib,config,packs,engines}/**/*.{rb,yml,yaml,erb,rake}"

  def initialize(root, folder)
    @root = root
    @folder = folder
  end

  def call
    sources = Dir.glob(SEARCHED, base: @root).to_h { |path| [ path, File.read(File.join(@root, path)) ] }

    Dir.glob("#{@folder}/**/*.rb", base: @root).sort.reject do |path|
      name = camelize(File.basename(path, ".rb"))
      # The class name alone, or its file name as a symbol or string: both count as a use.
      used = /\b#{name}\b|\b#{File.basename(path, ".rb")}\b/

      sources.any? { |other, text| other != path && used.match?(text) }
    end
  end

  private

  def camelize(name) = name.split("_").map(&:capitalize).join
end

puts Unreferenced.new(Dir.pwd, ARGV.fetch(0, "app/services")).call if $PROGRAM_NAME == __FILE__
