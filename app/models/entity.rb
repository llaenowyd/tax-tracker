class Entity
  def key
    raise NotImplementedError, "Subclasses must implement #key"
  end

  def export_data
    raise NotImplementedError, "Subclasses must implement #export_data"
  end

  def import_data(data_array)
    raise NotImplementedError, "Subclasses must implement #import_data"
  end
end
