module Gmail
  # Extracts the fields we care about from a raw Gmail API message object.
  class MessageParser
    def initialize(gmail_message)
      @msg = gmail_message
      @headers = (@msg.payload&.headers || []).each_with_object({}) do |h, acc|
        acc[h.name.to_s.downcase] = h.value
      end
    end

    def to_attributes
      from_name, from_email = parse_address(@headers["from"])
      {
        gmail_id: @msg.id,
        thread_id: @msg.thread_id,
        rfc822_message_id: @headers["message-id"],
        from_email: from_email,
        from_name: from_name,
        to_emails: @headers["to"],
        subject: @headers["subject"],
        snippet: @msg.snippet,
        body_text: body_text,
        message_date: parse_date
      }
    end

    def body_text
      text = extract_part(@msg.payload, "text/plain")
      text ||= strip_html(extract_part(@msg.payload, "text/html"))
      (text || @msg.snippet).to_s.strip
    end

    private

    def extract_part(part, mime)
      return nil if part.nil?
      if part.mime_type == mime && part.body&.data.present?
        return part.body.data
      end
      (part.parts || []).each do |sub|
        found = extract_part(sub, mime)
        return found if found
      end
      nil
    end

    def strip_html(html)
      return nil if html.blank?
      html.gsub(/<br\s*\/?>/i, "\n").gsub(/<\/p>/i, "\n\n").gsub(/<[^>]+>/, "").then { |s| CGI.unescapeHTML(s) }
    end

    def parse_address(value)
      return [ nil, nil ] if value.blank?
      if value =~ /\A\s*"?([^"<]*)"?\s*<([^>]+)>/
        [ $1.strip.presence, $2.strip.downcase ]
      else
        [ nil, value.strip.downcase ]
      end
    end

    def parse_date
      Time.at(@msg.internal_date.to_i / 1000) if @msg.internal_date
    rescue
      nil
    end
  end
end
