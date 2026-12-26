# Turns a GitHub release body into the notes shown on the site. The site has its
# own download cards and install guide, so sections about picking, downloading or
# verifying files go, and links to other releases stay on the site.
module ReleaseNotes
  DROPPED_SECTION = /\A(which file|downloads?|assets|checksums?|sha-?256.*|(check|verify)(ing)? .*(downloads?|files?|checksums?))\z/i
  VERIFY_COMMAND = /sha256sum|shasum|SHA256SUMS|gh attestation/i
  HEADING = /\A(\#{1,6})\s+(.+?)\s*#*\s*\z/
  FENCE = /\A\s*(`{3,}|~{3,})/
  RELEASE_LINK = %r{#{Regexp.escape(Site::RELEASES)}/tag/v(\d+\.\d+\.\d+)}

  def self.clean(body)
    kept = []
    dropped_level = nil

    blocks(body.to_s.gsub("\r\n", "\n")).each do |block|
      if !block.match?(FENCE) && (heading = block.match(HEADING))
        level = heading[1].size
        dropped_level = nil if dropped_level && level <= dropped_level
        dropped_level ||= level if heading[2].match?(DROPPED_SECTION)
      end
      next if dropped_level || (block.match?(FENCE) && block.match?(VERIFY_COMMAND))

      kept << block
    end

    kept.join.gsub(RELEASE_LINK, '/releases#v\1').gsub(/\n{3,}/, "\n\n").strip
  end

  # Single lines, except that a fenced code block is one piece: a "# comment"
  # inside it is not a heading.
  def self.blocks(text)
    fence = nil
    text.lines.each_with_object([]) do |line, blocks|
      if fence
        blocks.last << line
        fence = nil if line.strip.match?(/\A#{Regexp.escape(fence)}+\z/)
      else
        blocks << line.dup
        fence = line[FENCE, 1]
      end
    end
  end
  private_class_method :blocks
end
