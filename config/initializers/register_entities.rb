# Register entities to EntityRegistry for export/import.
# We use to_prepare to ensure it works correctly with class reloading in development.
Rails.application.config.to_prepare do
  EntityRegistry.clear!
  EntityRegistry.register(IncomeSourceEntity.new)
  EntityRegistry.register(IncomeReceivedEntity.new)
end
