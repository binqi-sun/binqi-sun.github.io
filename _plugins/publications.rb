require "bibtex"
require "date"
require "latex/decode"

module Jekyll
  class Publications < Generator
    LINKS = { paper: "Paper", code: "Code" }.freeze
    DISPLAY_FIELDS = (LINKS.keys + %i[abbr bibtex_show date]).freeze

    def generate(site)
      path = File.join(site.source, "_data", "personal", "publications", "papers.bib")
      bibliography = BibTeX.parse(File.read(path))
      unless bibliography.errors.empty?
        raise Errors::FatalException, "Unable to parse #{path}: #{bibliography.errors.join(', ')}"
      end

      records = bibliography.replace.join.entries.values.map { |entry| publication(entry, site.config.fetch("title")) }
      by_key = records.to_h { |record| [record.fetch("key"), record] }
      data = site.data.fetch("personal").fetch("publications")
      selected_keys = data.fetch("selected")
      if selected_keys.uniq != selected_keys
        raise Errors::FatalException, "Duplicate entry in _data/personal/publications/selected.yml"
      end
      data["featured"] = selected_keys.map do |key|
        by_key.fetch(key) { raise Errors::FatalException, "Unknown selected publication: #{key}" }
      end
      data["years"] = records.group_by { |record| record.fetch("year") }.sort.reverse.map do |year, papers|
        dated, undated = papers.partition { |paper| paper["date"] }
        { "year" => year, "papers" => dated.sort_by { |paper| -paper.fetch("date").jd } + undated }
      end
    end

    private

    def publication(entry, owner)
      year = Integer(entry[:year].to_s, 10)
      date = entry[:date] && Date.iso8601(entry[:date].to_s)
      if date && date.year != year
        raise ArgumentError, "date and year differ"
      end

      {
        "key" => entry.key,
        "title" => text(entry[:title]),
        "authors" => entry[:author].to_a.map { |author| author_display(author, owner) },
        "year" => year,
        "date" => date,
        "venue" => venue(entry),
        "abbr" => text(entry[:abbr]),
        "note" => text(entry[:note]),
        "bibtex" => citation(entry),
        "links" => links(entry)
      }
    rescue ArgumentError => error
      raise Errors::FatalException, "#{entry.key}: #{error.message}"
    end

    def author_display(author, owner)
      name = text([author.first, author.prefix, author.last, author.suffix].compact.join(" "))
      { "name" => name, "self" => name.delete("*†¶&^") == owner }
    end

    def venue(entry)
      return "In #{text(entry[:booktitle])}" if entry[:booktitle]

      text(entry[:journal] || entry[:school])
    end

    def citation(entry)
      return unless entry[:bibtex_show].to_s == "true"

      copy = entry.dup
      DISPLAY_FIELDS.each { |field| copy.fields.delete(field) }
      copy.to_s.strip
    end

    def links(entry)
      LINKS.filter_map do |field, label|
        url = entry[field].to_s.strip
        { "label" => label, "url" => url } unless url.empty?
      end
    end

    def text(value)
      LaTeX.decode(value.to_s).strip
    end
  end
end
