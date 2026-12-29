class RecipeCard < Bridgetown::Component
  using Bridgetown::Refinements

  attr_reader :resource, :embedded, :show_print

  Section = Struct.new(
    :title,
    :slug,
    :markdown,
    :notes,
    keyword_init: true
  )

  def initialize(resource:, embedded: false, show_print: true, id: nil)
    @resource = resource
    @embedded = embedded
    @show_print = show_print
    @id = id
  end

  def before_render
    @resource = helpers.site.collections.recipes.find do |item|
      item.relative_path.to_s.end_with?("#{resource}.md")
    end if resource.is_a?(String)
  end

  def recipe_id
    @id || "recipe-#{resource.data.title.to_s.dasherize.tr(" ", "-")}"

  end

  def title
    resource.data.title
  end

  def description
    resource.data.description || resource.data.subtitle
  end

  def tags
    value = resource.data.tags || resource.data.tag

    case value
    when String
      [value]
    else
      Array(value)
    end
  end

  def facts
    Array(resource.data.facts).filter_map do |label, value|
      next if label.to_s.strip.empty? || value.nil?

      [humanize_fact_label(label), value]
    end
  end

  def image
    value = resource.data.image

    value.is_a?(String) ? { "path" => value } : value
  end

  def image_path
    return unless image

    path = image.respond_to?(:path) ? image.path : image["path"]
    width = resource.data.image_width

    width ? resized_image_path(path, width:) : path
  end

  def image_alt
    return unless image

    explicit_alt =
      if image.respond_to?(:alt)
        image.alt
      else
        image["alt"]
      end

    !explicit_alt.nil? && !explicit_alt.empty? || resource.data.image_alt || "#{title} recipe"
  end

  def tab_sections
    sections.reject(&:notes)
  end

  def notes_sections
    sections.select(&:notes)
  end

  def rendered_markdown(markdown)
    html -> { markdownify(markdown.to_s) }
  end

  private

  def sections
    @sections ||= begin
      source, footnotes = extract_footnotes(resource.untransformed_content.to_s)
      parsed = split_sections(source)
      used_slugs = {}

      parsed.map do |heading, body|
        notes = normalize_heading(heading).casecmp("notes").zero?
        title = normalize_heading(heading)
        slug = unique_slug(title.to_s.dasherize.tr(" ", "-"), used_slugs)

        Section.new(
          title:,
          slug:,
          markdown: append_referenced_footnotes(body, footnotes),
          notes:
        )
      end
    end
  end

  def split_sections(source)
    matches = source.to_enum(
      :scan,
      /^(\#{1,6})[ \t]+(.+?)[ \t]*\#*[ \t]*$\n?/m
    ).map { Regexp.last_match }

    return [] if matches.empty?

    matches.each_with_index.map do |match, index|
      heading = match[2]
      body_start = match.end(0)
      body_end = matches[index + 1]&.begin(0) || source.length

      [heading, source[body_start...body_end].strip]
    end
  end

  def normalize_heading(heading)
    strip_html(markdownify(heading.to_s))
      .strip
      .sub(/:\z/, "")
  end

  def unique_slug(base, used_slugs)
    base = "section" if base.empty?
    used_slugs[base] = used_slugs.fetch(base, 0) + 1

    used_slugs[base] == 1 ? base : "#{base}-#{used_slugs[base]}"
  end

  def humanize_fact_label(label)
    label
      .to_s
      .tr("_-", "  ")
      .split
      .map(&:capitalize)
      .join(" ")
  end

  def extract_footnotes(source)
    definitions = {}

    source = source.each_line.reject do |line|
      if line.match?(/^\[\^([^\]]+)\]:[ \t]*(.*)$/)
        label, text = line.match(/^\[\^([^\]]+)\]:[ \t]*(.*)$/).captures
        definitions[label] = text
        true
      else
        false
      end
    end.join

    [source, definitions]
  end

  def append_referenced_footnotes(markdown, definitions)
    references = markdown.scan(/\[\^([^\]]+)\]/).flatten.uniq
    used = references.filter_map do |reference|
      definition = definitions[reference]
      "[^#{reference}]: #{definition}" if definition
    end

    [markdown, *used].join("\n\n")
  end
end
