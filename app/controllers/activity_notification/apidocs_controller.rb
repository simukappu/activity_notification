module ActivityNotification
  # Controller to publish the OpenAPI document of the REST API.
  class ApidocsController < ActivityNotification.config.parent_controller.constantize
    # Path of the OpenAPI document of the REST API
    OPENAPI_DOCUMENT_PATH = File.expand_path('../../../lib/activity_notification/openapi.json', __dir__).freeze

    # Returns the OpenAPI document of the REST API.
    # @return [Hash] OpenAPI document with the version of activity_notification
    def self.openapi_document
      @openapi_document ||= JSON.parse(File.read(OPENAPI_DOCUMENT_PATH)).tap do |document|
        document['info']['version'] = ActivityNotification::VERSION
      end.freeze
    end

    # Returns the OpenAPI document of the REST API.
    # GET /apidocs
    def index
      render json: self.class.openapi_document
    end
  end
end
