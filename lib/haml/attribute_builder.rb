# frozen_string_literal: true
require 'haml/object_ref'

module Haml::AttributeBuilder
  class << self
    def build(escape_attrs, quote, format, object_ref, *hashes)
      hashes << Haml::ObjectRef.parse(object_ref) if object_ref
      buf  = +''
      hash = merge_all_attrs(hashes)

      if hash.size <= 1
        hash.each do |key, value|
          append_attribute!(buf, escape_attrs, quote, format, key, value)
        end
      else
        keys = hash.keys
        keys.sort!
        keys.each do |key|
          append_attribute!(buf, escape_attrs, quote, format, key, hash[key])
        end
      end
      buf
    end

    def build_id(escape_attrs, *values)
      if values.size == 1
        value = values.first
        if value.is_a?(String)
          return escape_html(escape_attrs, value)
        elsif !value
          return ''
        elsif !value.is_a?(Array)
          return escape_html(escape_attrs, value.to_s)
        end
        values = value.flatten
      else
        values.flatten!
      end

      values.select! { |v| v }
      escape_html(escape_attrs, values.join('_'))
    end

    def build_class(escape_attrs, *values)
      if values.size == 1
        value = values.first
        case
        when value.is_a?(String)
          return escape_html(escape_attrs, value)
        when value.is_a?(Array)
          classes = []
          i = 0
          len = value.length
          while i < len
            v = value[i]
            if v.is_a?(String)
              classes << v
            elsif v.is_a?(Array)
              append_class_array(classes, v)
            elsif v
              classes << v.to_s
            end
            i += 1
          end
          return '' if classes.empty?
          return escape_html(escape_attrs, classes.first) if classes.size == 1

          classes.uniq!
          return escape_html(escape_attrs, classes.join(' '))
        when value
          return escape_html(escape_attrs, value.to_s)
        else
          return ''
        end
      end

      classes = []
      i = 0
      len = values.length
      while i < len
        value = values[i]
        if value.is_a?(String)
          classes.concat(value.split(' ')) unless value.empty?
        elsif value.is_a?(Array)
          append_class_array(classes, value)
        elsif value
          classes << value.to_s
        end
        i += 1
      end
      return '' if classes.empty?
      return escape_html(escape_attrs, classes.first) if classes.size == 1

      classes.uniq!
      escape_html(escape_attrs, classes.join(' '))
    end

    def build_data(escape_attrs, quote, format, *hashes)
      buf = +''
      append_data_attribute!(buf, 'data', escape_attrs, quote, format, hashes)
      buf
    end

    def build_aria(escape_attrs, quote, format, *hashes)
      buf = +''
      append_data_attribute!(buf, 'aria', escape_attrs, quote, format, hashes)
      buf
    end

    private

    def append_attribute!(buf, escape_attrs, quote, format, key, value)
      case key
      when 'id'
        buf << ' id=' << quote << build_id(escape_attrs, *value) << quote
      when 'class'
        buf << ' class=' << quote << build_class(escape_attrs, *value) << quote
      when 'data'
        append_data_attribute!(buf, 'data', escape_attrs, quote, format, value)
      when 'aria'
        append_data_attribute!(buf, 'aria', escape_attrs, quote, format, value)
      else
        if boolean_attribute?(key)
          build_boolean!(escape_attrs, quote, format, buf, key, value)
        else
          buf << ' ' << key << '=' << quote << escape_html(escape_attrs, value.to_s) << quote
        end
      end
    end

    def append_class_array(target, values)
      i = 0
      len = values.length
      while i < len
        v = values[i]
        if v.is_a?(String)
          target << v
        elsif v.is_a?(Array)
          append_class_array(target, v)
        elsif v
          target << v.to_s
        end
        i += 1
      end
    end

    def boolean_attribute?(key)
      Haml::BOOLEAN_ATTRIBUTES.include?(key) || key.start_with?('data-', 'aria-')
    end

    def build_data_attribute(key, escape_attrs, quote, format, *hashes)
      buf = +''
      prefix = key.is_a?(Symbol) ? key.name : key.to_s
      append_data_attribute!(buf, prefix, escape_attrs, quote, format, hashes)
      buf
    end

    def append_data_attribute!(buf, prefix, escape_attrs, quote, format, hashes)
      if hashes.size > 1 && hashes.all? { |h| h.is_a?(Hash) }
        data_value = merge_all_attrs(hashes)
      else
        data_value = hashes.last
      end

      if data_value.is_a?(Hash)
        hash = {}
        flatten_attributes_into(hash, prefix, data_value)
        if hash.size <= 1
          hash.each do |k, v|
            append_data_entry!(buf, escape_attrs, quote, format, k, v)
          end
        else
          keys = hash.keys
          keys.sort!
          keys.each do |k|
            append_data_entry!(buf, escape_attrs, quote, format, k, hash[k])
          end
        end
      elsif data_value
        append_data_entry!(buf, escape_attrs, quote, format, prefix, data_value)
      end
    end

    def append_data_entry!(buf, escape_attrs, quote, format, key, value)
      case value
      when true
        build_boolean!(escape_attrs, quote, format, buf, key, value)
      when nil, false
        # noop
      else
        buf << ' ' << key << '=' << quote << escape_html(escape_attrs, value.to_s) << quote
      end
    end

    def flatten_attributes_into(flattened, prefix, attributes)
      attributes.each do |key, value|
        # Recursing into a hash which contains itself would never end.
        next if value.equal?(attributes)

        full_key = if key.nil?
          prefix
        else
          k = key.is_a?(Symbol) ? key.name : key.to_s
          k = k.tr('_', '-') if k.include?('_')
          "#{prefix}-#{k}"
        end

        if value.is_a?(Hash)
          flatten_attributes_into(flattened, full_key, value)
        elsif value
          flattened[full_key] = value
        end
      end
    end

    def merge_all_attrs(hashes)
      merged = {}
      hashes.each do |hash|
        unless hash.is_a?(Hash)
          raise ArgumentError, "Non-hash object is given to attributes!"
        end
        hash.each do |key, value|
          # Symbol#name hands back the interned String; to_s allocates one per render.
          key = key.is_a?(Symbol) ? key.name : key.to_s
          case key
          when 'id', 'class', 'data', 'aria'
            merged[key] ||= []
            merged[key] << value
          else
            merged[key] = value
          end
        end
      end
      merged
    end

    def build_boolean!(escape_attrs, quote, format, buf, key, value)
      case value
      when true
        case format
        when :xhtml
          buf << ' ' << key << '=' << quote << key << quote
        else
          buf << ' ' << key
        end
      when false, nil
        # omitted
      else
        buf << ' ' << key << '=' << quote << escape_html(escape_attrs, value.to_s) << quote
      end
    end

    def escape_html(escape_attrs, str)
      if escape_attrs
        Haml::Util.escape_html(str)
      else
        str
      end
    end
  end
end
