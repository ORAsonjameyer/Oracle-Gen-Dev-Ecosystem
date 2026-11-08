-- App 101 document and vector-search objects. Connect as GENDEV.
SELECT id, document_title, filename FROM documentation_tab ORDER BY id;
SELECT chunk_id, document_title, SUBSTR(chunk_data, 1, 200) AS preview
  FROM knowledge_search ORDER BY document_title, chunk_id FETCH FIRST 10 ROWS ONLY;
