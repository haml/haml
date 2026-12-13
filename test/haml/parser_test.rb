# frozen_string_literal: true

describe Haml::Parser do
  def parse_tag(haml)
    Haml::Parser.new({}).call(haml).children.first.value
  end

  describe '.parse_class_and_id' do
    it 'unescapes escaped characters in names' do
      assert_equal(
        { 'class' => 'mt-0.5 w-1/2', 'id' => 'a:b' },
        Haml::Parser.parse_class_and_id('.mt-0\.5.w-1\/2#a\:b'),
      )
    end

    it 'unescapes an escaped backslash' do
      assert_equal({ 'class' => 'a\\ b' }, Haml::Parser.parse_class_and_id('.a\\\\.b'))
    end
  end

  describe 'class and id shorthand with escaped characters' do
    it 'reads the name past an escaped character' do
      tag = parse_tag('%p.min-w-\[220px\]#a\.b text')
      assert_equal({ 'class' => 'min-w-[220px]', 'id' => 'a.b' }, tag[:attributes])
      assert_equal('text', tag[:value])
    end

    it 'reads the attributes, action and value after the name' do
      tag = parse_tag(%q|.w-1\/2{ title: 'x' }= value|)
      assert_equal({ 'class' => 'w-1/2' }, tag[:attributes])
      assert_equal("{ title: 'x' }", tag[:dynamic_attributes].old)
      assert(tag[:parse])
      assert_equal('value', tag[:value])
    end

    it 'leaves a backslash before a letter, a digit or whitespace as text' do
      tag = parse_tag('%p.a\b')
      assert_equal({ 'class' => 'a' }, tag[:attributes])
      assert_equal('\b', tag[:value])
    end

    it 'leaves a backslash before a non-ASCII character as text' do
      tag = parse_tag('%p.a\é')
      assert_equal({ 'class' => 'a' }, tag[:attributes])
      assert_equal('\é', tag[:value])
    end

    it 'leaves an escaped interpolation after the name as text' do
      tag = parse_tag('%p.a\#{b}')
      assert_equal({ 'class' => 'a' }, tag[:attributes])
      assert_equal(parse_tag('%p \#{b}')[:value], tag[:value])
    end

    it 'leaves a backslash after a tag name as text' do
      tag = parse_tag('%p\.a')
      assert_equal({}, tag[:attributes])
      assert_equal('\.a', tag[:value])
    end

    it 'raises on an empty name after an escaped character' do
      error = assert_raises(Haml::SyntaxError) { parse_tag('.a\..') }
      assert_equal(Haml::Error.message(:illegal_element), error.message)
    end
  end
end
