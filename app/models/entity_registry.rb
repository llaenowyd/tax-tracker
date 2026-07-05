class EntityRegistry
  class << self
    def register(entity)
      raise ArgumentError, "Must be an instance of Entity" unless entity.is_a?(Entity)
      @entities ||= []
      @entities << entity unless @entities.include?(entity)
    end

    def save
      {
        "data" => (@entities || []).each_with_object({}) do |entity, hash|
          hash[entity.key] = entity.export_data
        end
      }
    end

    def load(json_data)
      data = json_data["data"] || json_data[:data] || {}
      ActiveRecord::Base.transaction do
        (@entities || []).each do |entity|
          entity_data = data[entity.key.to_s] || data[entity.key.to_sym] || []
          entity.import_data(entity_data)
        end
      end
    end

    def clear!
      @entities = []
    end
  end
end
