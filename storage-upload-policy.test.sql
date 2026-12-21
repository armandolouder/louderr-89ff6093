-- Run with the Lovable Cloud read-query tool. Every passed value must be true.
WITH upload_policies AS (
  SELECT policyname, roles, with_check
  FROM pg_policies
  WHERE schemaname = 'storage' AND tablename = 'objects'
    AND cmd IN ('INSERT', 'ALL')
), cases(test_name, caller_id, bucket_id, object_name, expected) AS (
  VALUES
    ('own folder allowed', '11111111-1111-1111-1111-111111111111', 'whatsapp-media', '11111111-1111-1111-1111-111111111111/images/test.png', true),
    ('other account denied', '11111111-1111-1111-1111-111111111111', 'whatsapp-media', '22222222-2222-2222-2222-222222222222/images/test.png', false),
    ('shared folder denied', '11111111-1111-1111-1111-111111111111', 'whatsapp-media', 'images/test.png', false),
    ('signed out denied', NULL, 'whatsapp-media', '11111111-1111-1111-1111-111111111111/images/test.png', false),
    ('other bucket denied', '11111111-1111-1111-1111-111111111111', 'other-bucket', '11111111-1111-1111-1111-111111111111/images/test.png', false)
)
SELECT 'only owner-bound authenticated upload policy remains' AS test_name,
  count(*) = 1 AND bool_and(
    policyname = 'Owner can upload own whatsapp media'
    AND roles = ARRAY['authenticated']::name[]
    AND with_check = '((bucket_id = ''whatsapp-media''::text) AND ((auth.uid())::text = (storage.foldername(name))[1]))'
  ) AS passed
FROM upload_policies
UNION ALL
SELECT test_name,
  COALESCE(bucket_id = 'whatsapp-media' AND caller_id = (storage.foldername(object_name))[1], false) = expected AS passed
FROM cases;