# frozen_string_literal: true

require 'haml/cli'
require 'open3'
require 'rbconfig'

describe Haml::CLI do
  def run_cli(source, *args)
    executable = File.expand_path('../../exe/haml', __dir__)
    Open3.capture3(RbConfig.ruby, executable, *args, '-', stdin_data: source)
  end

  invalid_template = "%p text\n  %em nested\n"

  [['parse'], ['temple'], ['compile', '--check']].each do |args|
    it "exits unsuccessfully for invalid Haml with #{args.join(' ')}" do
      stdout, stderr, status = run_cli(invalid_template, *args)

      assert_empty stdout
      assert_match(/Illegal nesting/, stderr)
      refute status.success?
    end
  end

  it 'checks syntax without evaluating the template' do
    stdout, stderr, status = run_cli("- raise 'template was evaluated'\n%p valid\n", 'compile', '--check')

    assert status.success?, stderr
    assert_equal "Syntax OK\n", stdout
    assert_empty stderr
  end

  describe '#temple' do
    def redirect_output
      out, $stdout = $stdout, StringIO.new
      yield
    ensure
      $stdout = out
    end

    it 'does not crash when compiling a tag' do
      redirect_output do
        f = Tempfile.open('haml')
        f.write('%input{ hash }')
        f.close
        Haml::CLI.new.temple(f.path)
      end
    end
  end
end
