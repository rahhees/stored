create database LibrarayDB;

Use LibrarayDB;


CREATE TABLE Authors (
    AuthorID INT PRIMARY KEY IDENTITY(1,1),
    AuthorName VARCHAR(100) NOT NULL
);

CREATE TABLE Books (
    BookID INT PRIMARY KEY IDENTITY(1,1),
    Title VARCHAR(200) NOT NULL,
    AuthorID INT NOT NULL,
    FOREIGN KEY (AuthorID) REFERENCES Authors(AuthorID)
);

CREATE TABLE BookCopies (
    CopyID INT PRIMARY KEY IDENTITY(1,1),
    BookID INT NOT NULL,
    IsAvailable BIT DEFAULT 1,
    FOREIGN KEY (BookID) REFERENCES Books(BookID)
);

CREATE TABLE Users (
    UserID INT PRIMARY KEY IDENTITY(1,1),
    FullName VARCHAR(100) NOT NULL
);

CREATE TABLE Borrowing (
    BorrowID INT PRIMARY KEY IDENTITY(1,1),
    UserID INT NOT NULL,
    CopyID INT NOT NULL,
    BorrowDate DATE NOT NULL DEFAULT GETDATE(),
    ReturnDate DATE NULL,
    FOREIGN KEY (UserID) REFERENCES Users(UserID),
    FOREIGN KEY (CopyID) REFERENCES BookCopies(CopyID)
);

INSERT INTO Authors (AuthorName)
VALUES ('George Orwell'),
       ('J.K. Rowling'),
       ('Stephen King');

INSERT INTO Books (Title, AuthorID)
VALUES ('1984', 1),
       ('Animal Farm', 1),
       ('Harry Potter and the Philosopher''s Stone', 2),
       ('The Shining', 3);

INSERT INTO BookCopies (BookID, IsAvailable)
VALUES 
(1, 1), (1, 1),
(2, 1),
(3, 1), (3, 1), (3, 1),
(4, 1);

INSERT INTO Users (FullName)
VALUES ('John Doe'),
       ('Alice Johnson'),
       ('Robert Martin');

   
CREATE PROCEDURE CheckoutBook
    @UserID INT,
    @CopyID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM BookCopies WHERE CopyID = @CopyID AND IsAvailable = 1)
    BEGIN
        RAISERROR ('Book copy is not available.', 16, 1);
        RETURN;
    END

    UPDATE BookCopies
    SET IsAvailable = 0
    WHERE CopyID = @CopyID;

    INSERT INTO Borrowing(UserID, CopyID, BorrowDate)
    VALUES (@UserID, @CopyID,GETDATE());
END

CREATE PROCEDURE ReturnBook
    @UserID INT,
    @CopyID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1 FROM Borrowing
        WHERE UserID = @UserID AND CopyID = @CopyID AND ReturnDate IS NULL
    )
    BEGIN
        RAISERROR ('No active borrowing found.', 16, 1);
        RETURN;
    END

    UPDATE Borrowing
    SET ReturnDate = GETDATE()
    WHERE UserID = @UserID AND CopyID = @CopyID AND ReturnDate IS NULL;

    UPDATE BookCopies
    SET IsAvailable = 1
    WHERE CopyID = @CopyID;
END

GO


CREATE FUNCTION GetBookCountByAuthor(@AuthorID INT)
RETURNS INT
AS
BEGIN
    DECLARE @BookCount INT;

    SELECT @BookCount = COUNT(*)
    FROM Books
    WHERE AuthorID = @AuthorID;

    RETURN @BookCount;
END
GO


CREATE FUNCTION GetOverdueBorrowings()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        B.BorrowID,
        B.UserID,
        B.CopyID,
        B.BorrowDate
    FROM Borrowing B
    WHERE B.ReturnDate IS NULL
      AND B.BorrowDate < DATEADD(WEEK, -1, GETDATE())
);


EXEC CheckoutBook @UserID = 1, @CopyID = 1;
EXEC ReturnBook @UserID = 1, @CopyID = 1;
SELECT dbo.GetBookCountByAuthor(1) AS BookCount;
SELECT * FROM dbo.GetOverdueBorrowings();

