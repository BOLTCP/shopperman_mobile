-- PostgreSQL setup for ltree category hierarchy
-- All ltree operations are now handled client-side in Dart (see entity_relations.dart)

-- Enable ltree extension if not already enabled
CREATE EXTENSION IF NOT EXISTS ltree;

-- Function to initialize path for root categories (categories without parents)
-- This should be called when creating a new category that has no parent
CREATE OR REPLACE FUNCTION initialize_category_path()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.path IS NULL THEN
    NEW.path := NEW.slug::ltree;
    IF NEW.slug IS NULL THEN
      NEW.path := NEW.uuid::ltree;
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

-- Create trigger to auto-initialize path for new categories
DROP TRIGGER IF EXISTS initialize_category_path_trigger ON categories;
CREATE TRIGGER initialize_category_path_trigger
  BEFORE INSERT ON categories
  FOR EACH ROW
  EXECUTE FUNCTION initialize_category_path();

-- Note: The following RPC functions are no longer needed as all ltree operations
-- are now performed client-side in Dart using the LtreeHelper class:
-- - check_direct_child (replaced by LtreeHelper.isDirectChild)
-- - check_descendant (replaced by LtreeHelper.isDescendant)
-- - check_related (replaced by LtreeHelper.areRelated)
-- - get_parent_path (replaced by LtreeHelper.getParentPath)
-- - get_direct_children (replaced by LtreeHelper.getDirectChildren)
