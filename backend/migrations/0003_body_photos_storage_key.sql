-- Photos are stored through a storage backend (STORAGE_BACKEND: local or oss), and a row
-- keeps the photo's key, photos/{user_id}/{photo_id}.jpg, instead of a server file path.
-- Rows written before this keep their old values (file paths); the development photos in
-- mirror_db were deleted before this migration, so it has none.

ALTER TABLE body_photos RENAME COLUMN file_path TO storage_key;
