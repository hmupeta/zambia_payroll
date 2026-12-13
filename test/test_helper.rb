ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Do NOT load fixtures. Tests build their own data explicitly.
    # This avoids the auto-generated placeholder fixtures (paye_bands.yml,
    # statutory_parameters.yml, tenants.yml) colliding with unique indexes.
    self.use_transactional_tests = true
    self.fixture_paths = [] if respond_to?(:fixture_paths=)
  end
end