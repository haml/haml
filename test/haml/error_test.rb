# frozen_string_literal: true

describe Haml::Engine do
  describe 'Error' do
    it 'raises an error when Haml::Parser is used independently' do
      assert_raises(Haml::Error) do
        Haml::Parser.new({}).call("%body\n  %div\n        %p")
      end
    end
  end

  describe 'SyntaxError' do
    it 'raises on runtime' do
      code = Haml::Engine.new.call("  %a")
      assert_raises(Haml::SyntaxError) do
        eval code
      end
    end

    it 'returns error with lines before error' do
      code = Haml::Engine.new.call("\n\n  %a")
      begin
        eval code
      rescue Haml::SyntaxError => e
        assert_equal(2, e.line)
      end
    end

    it 'reports the template line for unbalanced brackets' do
      ["ok\n%p[", "ok\n%p{"].each do |source|
        error = assert_raises(Haml::SyntaxError) { Haml::Template.new('test.haml') { source }.render }
        assert_equal 1, error.line
        assert_match(/\Atest\.haml:2\b/, error.backtrace.first)
      end
    end

    it 'reports the first line at the template start' do
      error = assert_raises(Haml::SyntaxError) { Haml::Template.new('test.haml', 10) { '%p[' }.render }
      assert_equal 0, error.line
      assert_match(/\Atest\.haml:10\b/, error.backtrace.first)
    end

    it 'keeps the parser start line out of the generated code' do
      parser = Haml::Parser.new(generator: true, line: 10)
      assert_equal 1, parser.call("ok\n%p[").line
    end

    it 'uses the explicit error line when it differs from the current line' do
      error = assert_raises(Haml::SyntaxError) { Haml::Template.new('test.haml') { "ok\n  bad" }.render }
      assert_equal 1, error.line
      assert_match(/\Atest\.haml:2\b/, error.backtrace.first)
    end

    describe 'unbalanced brackets' do
      def assert_unbalanced_brackets(haml)
        error = assert_raises(Haml::SyntaxError) { Haml::Parser.new({}).call(haml) }
        assert_equal(Haml::Error.message(:unbalanced_brackets), error.message)
      end

      it { assert_unbalanced_brackets(%q|%p{'foo => 'bar'}|) }
      it { assert_unbalanced_brackets(%q|%p{:foo => 'bar}|) }
      it { assert_unbalanced_brackets(%q|%p{:foo => 'bar"}|) }
    end

    describe 'Haml v1 syntax' do
      it 'returns an error with proper line number' do
        code = Haml::Engine.new.call(<<-HAML.unindent)
          %span
          - if true
            %div{ data: {
              hello: 'world',
            } }
        HAML
        begin
          eval code
        rescue Haml::SyntaxError => e
          assert_equal(3, e.line)
        end
      end
    end
  end

  describe 'FilterNotFound' do
    it 'raises on runtime' do
      code = Haml::Engine.new.call(":k0kubun")
      assert_raises(Haml::FilterNotFound) do
        eval code
      end
    end

    it 'returns error with lines before error' do
      code = Haml::Engine.new.call("\n\n:k0kubun")
      begin
        eval code
      rescue Haml::FilterNotFound => e
        assert_equal(2, e.line)
      end
    end
  end
end
