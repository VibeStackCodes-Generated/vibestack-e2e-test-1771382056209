CREATE TYPE best_season AS ENUM ('spring', 'summer', 'fall', 'winter', 'year-round');

CREATE TYPE article_status AS ENUM ('draft', 'review', 'published');

CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

CREATE TABLE IF NOT EXISTS author (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  bio TEXT,
  avatar_url TEXT,
  email TEXT NOT NULL UNIQUE,
  social_handle TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_author_user_id ON author (user_id);

CREATE TRIGGER trg_author_updated_at BEFORE UPDATE ON author FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TABLE IF NOT EXISTS destination (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  country TEXT NOT NULL,
  continent TEXT NOT NULL,
  description TEXT,
  best_season TEXT NOT NULL DEFAULT 'year-round',
  cover_image_url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TRIGGER trg_destination_updated_at BEFORE UPDATE ON destination FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TABLE IF NOT EXISTS tag (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  color TEXT NOT NULL DEFAULT '#0284c7',
  slug TEXT NOT NULL UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TRIGGER trg_tag_updated_at BEFORE UPDATE ON tag FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TABLE IF NOT EXISTS article (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  author_id UUID NOT NULL REFERENCES author(id) ON DELETE CASCADE,
  destination_id UUID REFERENCES destination(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE,
  status TEXT NOT NULL DEFAULT 'draft',
  published_at TIMESTAMPTZ,
  excerpt TEXT,
  content TEXT,
  cover_image_url TEXT,
  read_time_minutes INTEGER,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_article_author_id ON article (author_id);

CREATE INDEX idx_article_destination_id ON article (destination_id);

CREATE TRIGGER trg_article_updated_at BEFORE UPDATE ON article FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TABLE IF NOT EXISTS article_tag (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  article_id UUID NOT NULL REFERENCES article(id) ON DELETE CASCADE,
  tag_id UUID NOT NULL REFERENCES tag(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_article_tag_article_id ON article_tag (article_id);

CREATE INDEX idx_article_tag_tag_id ON article_tag (tag_id);

CREATE TRIGGER trg_article_tag_updated_at BEFORE UPDATE ON article_tag FOR EACH ROW EXECUTE FUNCTION update_updated_at();

ALTER TABLE author ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authors are viewable by anyone" ON author FOR SELECT TO authenticated USING (true);

CREATE POLICY "Users can insert own author profile" ON author FOR INSERT TO authenticated WITH CHECK ((select auth.uid()) = user_id);

CREATE POLICY "Users can update own author profile" ON author FOR UPDATE TO authenticated USING ((select auth.uid()) = user_id) WITH CHECK ((select auth.uid()) = user_id);

CREATE POLICY "Users can delete own author profile" ON author FOR DELETE TO authenticated USING ((select auth.uid()) = user_id);

ALTER TABLE destination ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Destinations viewable by anyone" ON destination FOR SELECT TO authenticated USING (true);

CREATE POLICY "Writers manage destinations" ON destination FOR ALL TO authenticated USING ((select auth.uid()) IS NOT NULL) WITH CHECK ((select auth.uid()) IS NOT NULL);

ALTER TABLE tag ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Tags viewable by anyone" ON tag FOR SELECT TO authenticated USING (true);

CREATE POLICY "Writers manage tags" ON tag FOR ALL TO authenticated USING ((select auth.uid()) IS NOT NULL) WITH CHECK ((select auth.uid()) IS NOT NULL);

ALTER TABLE article ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Published articles viewable by anyone" ON article FOR SELECT TO authenticated USING (status = 'published' OR (select auth.uid()) IS NOT NULL);

CREATE POLICY "Writers can insert articles" ON article FOR INSERT TO authenticated WITH CHECK ((select auth.uid()) IS NOT NULL);

CREATE POLICY "Writers can update articles" ON article FOR UPDATE TO authenticated USING ((select auth.uid()) IS NOT NULL) WITH CHECK ((select auth.uid()) IS NOT NULL);

CREATE POLICY "Writers can delete articles" ON article FOR DELETE TO authenticated USING ((select auth.uid()) IS NOT NULL);

ALTER TABLE article_tag ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Article tags viewable by anyone" ON article_tag FOR SELECT TO authenticated USING (true);

CREATE POLICY "Writers manage article tags" ON article_tag FOR ALL TO authenticated USING ((select auth.uid()) IS NOT NULL) WITH CHECK ((select auth.uid()) IS NOT NULL);