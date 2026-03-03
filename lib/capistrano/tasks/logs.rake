# frozen_string_literal: true

module Capistrano
  module NextJS
    class ColoredLogFormatter < SSHKit::Formatter::Abstract
      def initialize(stdout_color, stderr_color = nil)
        super($stdout)
        @stdout_color = stdout_color
        @stderr_color = stderr_color || stdout_color
      end

      def log_command_start(_cmd); end
      def log_command_exit(_cmd); end

      def log_command_data(_cmd, stream_type, data)
        color = stream_type == :stderr ? @stderr_color : @stdout_color
        $stdout.print "#{color}#{data}\e[0m"
        $stdout.flush
      end
    end
  end
end

namespace :logs do
  desc 'show logs'
  task :info do
    orig_output = SSHKit.config.output
    SSHKit.config.output = Capistrano::NextJS::ColoredLogFormatter.new("\e[32m")
    on roles fetch(:rake_roles, :app) do
      trap('INT') do
        print "\rDisconnecting... Done.\n"
        exit 0
      end
      execute "tail -n #{fetch(:logs_tail_lines)} -f #{shared_path}/log/nextjs.log"
    end
  ensure
    SSHKit.config.output = orig_output
  end

  desc 'show error logs'
  task :error do
    orig_output = SSHKit.config.output
    SSHKit.config.output = Capistrano::NextJS::ColoredLogFormatter.new("\e[31m")
    on roles fetch(:rake_roles, :app) do
      trap('INT') do
        print "\rDisconnecting... Done.\n"
        exit 0
      end
      execute "tail -n #{fetch(:logs_tail_lines)} -f #{shared_path}/log/nextjs-error.log"
    end
  ensure
    SSHKit.config.output = orig_output
  end

  desc 'show all logs (info and error)'
  task :all do
    orig_output = SSHKit.config.output

    # For :all we need a formatter that switches color based on tail's "==> filename <==" headers
    formatter = Class.new(SSHKit::Formatter::Abstract) do
      def initialize
        super($stdout)
        @current_color = "\e[32m" # green default
      end

      def log_command_start(_cmd); end
      def log_command_exit(_cmd); end

      def log_command_data(_cmd, _stream_type, data)
        data.each_line do |line|
          if line.include?('nextjs-error.log')
            @current_color = "\e[31m"
          elsif line.include?('nextjs.log')
            @current_color = "\e[32m"
          end
          $stdout.print "#{@current_color}#{line}\e[0m"
        end
        $stdout.flush
      end
    end.new

    SSHKit.config.output = formatter
    on roles fetch(:rake_roles, :app) do
      trap('INT') do
        print "\rDisconnecting... Done.\n"
        exit 0
      end
      execute "tail -n #{fetch(:logs_tail_lines)} -f #{shared_path}/log/nextjs.log #{shared_path}/log/nextjs-error.log"
    end
  ensure
    SSHKit.config.output = orig_output
  end
end
