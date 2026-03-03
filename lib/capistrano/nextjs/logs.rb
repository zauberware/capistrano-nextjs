# frozen_string_literal: true

module Capistrano
  module Nextjs
    class Logs < Capistrano::Plugin
      include NextjsCommon

      def define_tasks
        eval_rakefile File.expand_path('../tasks/logs.rake', __dir__)
      end

      def set_defaults
        set_if_empty :logs_tail_lines, 100
      end
    end
  end
end
