CREATE DATABASE CNTT6_SESSION15 ;
USE CNTT6_SESSION15;

CREATE TABLE users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE posts (
    post_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    content TEXT NOT NULL,
    like_count INT DEFAULT 0,
    comment_count INT DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id)
);

CREATE TABLE comments (
    comment_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT,
    user_id INT,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(user_id)
);

CREATE TABLE likes (
    like_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    post_id INT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, post_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id),
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE
);

CREATE TABLE friends (
    friendship_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    friend_id INT,
    status VARCHAR(20),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    CHECK (status IN ('pending', 'accepted')),
    CHECK (user_id <> friend_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id),
    FOREIGN KEY (friend_id) REFERENCES users(user_id)
);

CREATE UNIQUE INDEX idx_friend_unique
ON friends (
    (LEAST(user_id, friend_id)),
    (GREATEST(user_id, friend_id))
);

CREATE TABLE post_logs (
    log_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT,
    deleted_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE posts
ADD FULLTEXT(content);

DELIMITER $$

CREATE TRIGGER trg_like_insert
AFTER INSERT ON likes
FOR EACH ROW
BEGIN
    UPDATE posts
    SET like_count = like_count + 1
    WHERE post_id = NEW.post_id;
END $$

DELIMITER ;

DELIMITER $$

CREATE TRIGGER trg_like_delete
AFTER DELETE ON likes
FOR EACH ROW
BEGIN
    UPDATE posts
    SET like_count = like_count - 1
    WHERE post_id = OLD.post_id;
END $$

DELIMITER ;

DELIMITER $$

CREATE TRIGGER trg_comment_insert
AFTER INSERT ON comments
FOR EACH ROW
BEGIN
    UPDATE posts
    SET comment_count = comment_count + 1
    WHERE post_id = NEW.post_id;
END $$

DELIMITER ;

DELIMITER $$

CREATE TRIGGER trg_comment_delete
AFTER DELETE ON comments
FOR EACH ROW
BEGIN
    UPDATE posts
    SET comment_count = comment_count - 1
    WHERE post_id = OLD.post_id;
END $$

DELIMITER ;

DELIMITER $$

CREATE TRIGGER trg_post_delete
AFTER DELETE ON posts
FOR EACH ROW
BEGIN
    INSERT INTO post_logs(post_id)
    VALUES(OLD.post_id);
END $$

DELIMITER ;

DELIMITER $$

CREATE PROCEDURE register_user(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN
    INSERT INTO users(username, password, email)
    VALUES(p_username, p_password, p_email);
END $$

DELIMITER ;

DELIMITER $$

CREATE PROCEDURE create_post(
    IN p_user_id INT,
    IN p_content TEXT
)
BEGIN
    INSERT INTO posts(user_id, content)
    VALUES(p_user_id, p_content);
END $$

DELIMITER ;

DELIMITER $$

CREATE PROCEDURE accept_friend(
    IN p_friendship_id INT
)
BEGIN
    UPDATE friends
    SET status = 'accepted'
    WHERE friendship_id = p_friendship_id;
END $$

DELIMITER ;

DELIMITER $$

CREATE PROCEDURE delete_user_account(
    IN p_user_id INT
)
BEGIN

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
    END;

    START TRANSACTION;

    DELETE FROM likes
    WHERE user_id = p_user_id;

    DELETE FROM comments
    WHERE user_id = p_user_id;

    DELETE FROM friends
    WHERE user_id = p_user_id
    OR friend_id = p_user_id;

    DELETE FROM posts
    WHERE user_id = p_user_id;

    DELETE FROM users
    WHERE user_id = p_user_id;

    COMMIT;

END $$

DELIMITER ;

CREATE VIEW user_profile AS
SELECT
    u.user_id,
    u.username,
    u.email,
    COUNT(DISTINCT p.post_id) AS total_posts,
    SUM(p.like_count) AS total_likes,
    SUM(p.comment_count) AS total_comments
FROM users u
LEFT JOIN posts p
ON u.user_id = p.user_id
GROUP BY u.user_id;

DELIMITER $$

CREATE PROCEDURE user_report(
    IN p_user_id INT
)
BEGIN
    SELECT
        u.username,
        COUNT(DISTINCT p.post_id) AS total_posts,
        SUM(p.like_count) AS total_likes,
        SUM(p.comment_count) AS total_comments
    FROM users u
    LEFT JOIN posts p
    ON u.user_id = p.user_id
    WHERE u.user_id = p_user_id
    GROUP BY u.user_id;
END $$

DELIMITER ;

DELIMITER $$

CREATE PROCEDURE suggest_friends(
    IN p_user_id INT
)
BEGIN

    WITH my_friends AS (
        SELECT friend_id
        FROM friends
        WHERE user_id = p_user_id
        AND status = 'accepted'
    )

    SELECT DISTINCT f.friend_id
    FROM friends f
    WHERE f.user_id IN (
        SELECT friend_id FROM my_friends
    )
    AND f.friend_id <> p_user_id;

END $$

DELIMITER ;

INSERT INTO users(username, password, email)
VALUES
('dung', '123', 'dung@gmail.com'),
('an', '123', 'an@gmail.com'),
('nam', '123', 'nam@gmail.com');

INSERT INTO posts(user_id, content)
VALUES
(1, 'hello'),
(2, 'mysql'),
(3, 'social network');

INSERT INTO comments(post_id, user_id, content)
VALUES
(1, 2, 'hay'),
(1, 3, 'ok');

INSERT INTO likes(user_id, post_id)
VALUES
(2,1),
(3,1);

INSERT INTO friends(user_id, friend_id, status)
VALUES
(1,2,'pending'),
(2,3,'accepted');

CALL register_user('long','123','long@gmail.com');

CALL create_post(1,'bai viet moi');

CALL accept_friend(1);

CALL user_report(1);

CALL suggest_friends(1);

SELECT * FROM user_profile;

SELECT *
FROM posts
WHERE MATCH(content)
AGAINST('mysql');

CALL delete_user_account(3);