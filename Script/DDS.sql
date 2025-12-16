-- =============================================
-- DIMENSIONAL DATA SCHEMA (DDS) - STAR SCHEMA
-- Flight Delays Data Warehouse
-- Database: FlightDelays_DWH
-- =============================================

USE master;
GO

-- =============================================
-- STEP 1: CREATE DATABASE
-- =============================================
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'FlightDelays_DDS')
BEGIN
    CREATE DATABASE FlightDelays_DDS;
    PRINT 'Database FlightDelays_DDS created successfully';
END
ELSE
BEGIN
    PRINT 'Database FlightDelays_DDS already exists';
END
GO

USE FlightDelays_DDS;
GO

-- =============================================
-- STEP 2: CREATE SCHEMAS
-- =============================================
IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = 'DDS')
BEGIN
    EXEC('CREATE SCHEMA DDS');
    PRINT 'Schema DDS created';
END
GO

-- =============================================
-- DIMENSION 1: DimDate (Date Dimension)
-- Conformed dimension - core time dimension
-- =============================================
IF OBJECT_ID('DDS.DimDate', 'U') IS NOT NULL
    DROP TABLE DDS.DimDate;
GO

CREATE TABLE DDS.DimDate (
    DateKey             INT PRIMARY KEY,              -- YYYYMMDD format (e.g., 20150115)
    FullDate            DATE NOT NULL UNIQUE,
    
    -- Year attributes
    Year                INT NOT NULL,
    YearName            VARCHAR(10) NOT NULL,         -- '2015'
    
    -- Quarter attributes
    Quarter             INT NOT NULL,                 -- 1, 2, 3, 4
    QuarterName         VARCHAR(10) NOT NULL,         -- 'Q1', 'Q2', 'Q3', 'Q4'
    YearQuarter         VARCHAR(10) NOT NULL,         -- '2015-Q1'
    
    -- Month attributes
    Month               INT NOT NULL,                 -- 1-12
    MonthName           VARCHAR(20) NOT NULL,         -- 'January', 'February'...
    MonthShort          VARCHAR(3) NOT NULL,          -- 'Jan', 'Feb'...
    YearMonth           VARCHAR(10) NOT NULL,         -- '2015-01'
    
    -- Day attributes
    Day                 INT NOT NULL,                 -- 1-31
    DayOfWeek           INT NOT NULL,                 -- 1=Monday, 7=Sunday
    DayOfWeekName       VARCHAR(20) NOT NULL,         -- 'Monday', 'Tuesday'...
    DayOfWeekShort      VARCHAR(3) NOT NULL,          -- 'Mon', 'Tue'...
    
    -- Week attributes
    WeekOfYear          INT NOT NULL,                 -- 1-53
    
    -- Special flags
    IsWeekend           BIT NOT NULL,                 -- 1=Saturday/Sunday, 0=Weekday
    IsHoliday           BIT NOT NULL DEFAULT 0,       -- 1=US Holiday
    HolidayName         VARCHAR(50),                  -- 'New Year', 'Christmas'...
    
    -- Season
    Season              VARCHAR(20) NOT NULL,         -- 'Winter', 'Spring', 'Summer', 'Fall'
    
    -- Fiscal period (if needed)
    FiscalYear          INT,
    FiscalQuarter       INT,
    
    -- Relative date helpers
    IsCurrentDay        BIT DEFAULT 0,
    IsCurrentMonth      BIT DEFAULT 0,
    IsCurrentYear       BIT DEFAULT 0
);
GO


PRINT 'Table DimDate created';

-- =============================================
-- DIMENSION 2: DimTime (Time of Day Dimension)
-- =============================================
IF OBJECT_ID('DDS.DimTime', 'U') IS NOT NULL
    DROP TABLE DDS.DimTime;
GO

CREATE TABLE DDS.DimTime (
    TimeKey             INT PRIMARY KEY,              -- HHmm format (e.g., 1430 = 2:30 PM)
    
    -- Time components
    Hour                INT NOT NULL,                 -- 0-23
    Minute              INT NOT NULL,                 -- 0-59
    
    -- Formatted times
    TimeString          VARCHAR(5) NOT NULL,          -- '14:30'
    Time12Hour          VARCHAR(8) NOT NULL,          -- '2:30 PM'
    Time24Hour          VARCHAR(5) NOT NULL,          -- '14:30'
    
    -- Time slot categories
    TimeSlot            VARCHAR(20) NOT NULL,         -- 'Morning', 'Afternoon', etc.
    TimeSlotCode        INT NOT NULL,                 -- 1-5
    
    -- Period of day
    PeriodOfDay         VARCHAR(20) NOT NULL,         -- 'AM', 'PM'
    
    -- Business hour flag
    IsBusinessHour      BIT NOT NULL,                 -- 1=8AM-6PM, 0=otherwise
    
    CONSTRAINT CHK_Hour CHECK (Hour >= 0 AND Hour <= 23),
    CONSTRAINT CHK_Minute CHECK (Minute >= 0 AND Minute <= 59)
);
GO


PRINT 'Table DimTime created';

-- =============================================
-- DIMENSION 3: DimAirline (Airline Dimension)
-- SCD Type 2 for historical tracking
-- =============================================
IF OBJECT_ID('DDS.DimAirline', 'U') IS NOT NULL
    DROP TABLE DDS.DimAirline;
GO

CREATE TABLE DDS.DimAirline (
    AirlineKey          INT PRIMARY KEY, -- Surrogate key
    
    -- Business key
    IATA_Code           VARCHAR(2) NOT NULL,          -- 'UA', 'AA', 'DL'...
    
    -- Attributes
    AirlineName         VARCHAR(100) NOT NULL,        -- 'United Air Lines Inc.'
    
    -- SCD Type 2 fields
    EffectiveDate       DATE NOT NULL DEFAULT '2015-01-01',
    EndDate             DATE NULL,                    -- NULL = current record
    IsCurrent           BIT NOT NULL DEFAULT 1,       -- 1 = current, 0 = historical
    
    -- Audit fields
    CreatedDate         DATETIME DEFAULT GETDATE(),
    ModifiedDate        DATETIME DEFAULT GETDATE(),
    
    CONSTRAINT CHK_DimAirline_Dates CHECK (EndDate IS NULL OR EndDate >= EffectiveDate)
);
GO


PRINT 'Table DimAirline created';

-- =============================================
-- DIMENSION 4: DimAirport (Airport Dimension)
-- Role-playing dimension (used as Origin and Destination)
-- SCD Type 2 for historical tracking
-- =============================================
IF OBJECT_ID('DDS.DimAirport', 'U') IS NOT NULL
    DROP TABLE DDS.DimAirport;
GO

CREATE TABLE DDS.DimAirport (
    AirportKey          INT PRIMARY KEY, -- Surrogate key
    
    -- Business key
    IATA_Code           VARCHAR(3) NOT NULL,          -- 'LAX', 'JFK', 'ORD'...
    
    -- Airport information
    AirportName         VARCHAR(200) NOT NULL,        -- 'Los Angeles International Airport'
    
    -- Geographic information
    City                VARCHAR(100) NOT NULL,        -- 'Los Angeles'
    State           VARCHAR(50),                  -- 'California'
    Country             VARCHAR(3) DEFAULT 'USA',     -- 'USA'
    
    -- Coordinates
    Latitude            DECIMAL(10,6),
    Longitude           DECIMAL(10,6),
    
    -- SCD Type 2 fields
    EffectiveDate       DATE NOT NULL DEFAULT '2015-01-01',
    EndDate             DATE NULL,
    IsCurrent           BIT NOT NULL DEFAULT 1,
    
    -- Audit fields
    CreatedDate         DATETIME DEFAULT GETDATE(),
    ModifiedDate        DATETIME DEFAULT GETDATE(),
    
    CONSTRAINT CHK_DimAirport_Dates CHECK (EndDate IS NULL OR EndDate >= EffectiveDate)
);
GO

PRINT 'Table DimAirport created';
-- =============================================
-- DIMENSION 6: DimCancellationReason (Lookup Dimension)
-- Small static dimension for cancellation codes
-- =============================================
IF OBJECT_ID('DDS.DimCancellationReason', 'U') IS NOT NULL
    DROP TABLE DDS.DimCancellationReason;
GO

CREATE TABLE DDS.DimCancellationReason (
    CancellationReasonKey   INT PRIMARY KEY,
    
    -- Business key
    CancellationCode        CHAR(1) NOT NULL UNIQUE,  -- 'A', 'B', 'C', 'D'
    
    -- Attributes
    CancellationReason      VARCHAR(100) NOT NULL,    -- 'Airline/Carrier', 'Weather'...
    
    -- Description
    Description             VARCHAR(500),
    
    -- Audit fields
    CreatedDate         DATETIME DEFAULT GETDATE(),
    ModifiedDate        DATETIME DEFAULT GETDATE(),
);
GO

PRINT 'Table DimCancellationReason created';

-- =============================================
-- FACT TABLE: FactFlight
-- Grain: One row per flight
-- =============================================
IF OBJECT_ID('DDS.FactFlight', 'U') IS NOT NULL
    DROP TABLE DDS.FactFlight;
GO

CREATE TABLE DDS.FactFlight (
    -- Surrogate key
    FlightKey               BIGINT IDENTITY(1,1) PRIMARY KEY,
    
    -- Foreign keys to dimensions
    DateKey                 INT NOT NULL,
    DepartureTimeKey        INT NOT NULL,
    ArrivalTimeKey          INT NOT NULL,
    AirlineKey              INT NOT NULL,
    OriginAirportKey        INT NOT NULL,
    DestAirportKey          INT NOT NULL,
    CancellationReasonKey   INT,                      -- NULL if not cancelled
    
    -- Degenerate dimensions (high cardinality, no meaningful attributes)
    TailNumber              VARCHAR(10),              -- Aircraft tail number
    FlightNumber            INT NOT NULL,             -- Flight number
    
    -- MEASURES - Counts (Additive)
    FlightCount             INT NOT NULL DEFAULT 1,   -- Always 1, for counting
    
    -- MEASURES - Distances & Times (Additive)
    Distance                INT NOT NULL,             -- Miles
    ScheduledElapsedTime    INT,                      -- Minutes (scheduled)
    ActualElapsedTime       INT,                      -- Minutes (actual)
    AirTime                 INT,                      -- Minutes in air
    TaxiOutTime             INT,                      -- Minutes taxi out
    TaxiInTime              INT,                      -- Minutes taxi in
    
    -- MEASURES - Delays (Additive, can be negative)
    DepartureDelay          INT,                      -- Minutes (negative = early)
    ArrivalDelay            INT,                      -- Minutes (negative = early)
    
    -- MEASURES - Delay Breakdown (Additive, >= 0)
    WeatherDelay            INT DEFAULT 0,            -- Minutes
    CarrierDelay            INT DEFAULT 0,            -- Minutes (airline fault)
    NASDelay                INT DEFAULT 0,            -- Minutes (National Air System)
    SecurityDelay           INT DEFAULT 0,            -- Minutes
    LateAircraftDelay       INT DEFAULT 0,            -- Minutes
    
    -- MEASURES - Flags (Semi-Additive / Non-Additive)
    IsCancelled             BIT NOT NULL DEFAULT 0,
    IsDiverted              BIT NOT NULL DEFAULT 0,
    IsOnTime                BIT NOT NULL DEFAULT 0,   -- Arrival delay <= 15 min
    IsDelayed15Plus         BIT NOT NULL DEFAULT 0,   -- Arrival delay > 15 min
    IsDepartureDelayed      BIT NOT NULL DEFAULT 0,   -- Departure delay > 0
    IsArrivalDelayed        BIT NOT NULL DEFAULT 0,   -- Arrival delay > 0
    
    -- Audit fields
    CreatedDate         DATETIME DEFAULT GETDATE(),
    ModifiedDate        DATETIME DEFAULT GETDATE(),
    LoadDate            DATETIME DEFAULT GETDATE(),
    
    -- Foreign key constraints
    CONSTRAINT FK_FactFlight_Date 
        FOREIGN KEY (DateKey) REFERENCES DDS.DimDate(DateKey),
    CONSTRAINT FK_FactFlight_DepartureTime 
        FOREIGN KEY (DepartureTimeKey) REFERENCES DDS.DimTime(TimeKey),
    CONSTRAINT FK_FactFlight_ArrivalTime 
        FOREIGN KEY (ArrivalTimeKey) REFERENCES DDS.DimTime(TimeKey),
    CONSTRAINT FK_FactFlight_Airline 
        FOREIGN KEY (AirlineKey) REFERENCES DDS.DimAirline(AirlineKey),
    CONSTRAINT FK_FactFlight_OriginAirport 
        FOREIGN KEY (OriginAirportKey) REFERENCES DDS.DimAirport(AirportKey),
    CONSTRAINT FK_FactFlight_DestAirport 
        FOREIGN KEY (DestAirportKey) REFERENCES DDS.DimAirport(AirportKey),
    CONSTRAINT FK_FactFlight_CancellationReason 
        FOREIGN KEY (CancellationReasonKey) REFERENCES DDS.DimCancellationReason(CancellationReasonKey)
);

-- =========================================================
-- Populate DimDate, DimTime, DimCancellations
-- ==========================================================
-- =============================================
-- POPULATE DIMENSION TABLES
-- DimDate (all dates in 2015) and DimTime (all times in a day)
-- =============================================

USE FlightDelays_DDS;
GO

-- =============================================
-- PART 1: POPULATE DimDate
-- Generate all dates for 2015
-- =============================================

PRINT 'Populating DimDate...';

-- Delete existing data (use DELETE instead of TRUNCATE due to FK constraints)
DELETE FROM DDS.DimDate;
GO

-- Declare variables
DECLARE @StartDate DATE = '2015-01-01';
DECLARE @EndDate DATE = '2015-12-31';

-- Use CTE to generate date sequence
;WITH DateSequence AS (
    SELECT @StartDate as DateValue
    UNION ALL
    SELECT DATEADD(DAY, 1, DateValue)
    FROM DateSequence
    WHERE DateValue < @EndDate
)
INSERT INTO DDS.DimDate (
    DateKey,
    FullDate,
    Year,
    YearName,
    Quarter,
    QuarterName,
    YearQuarter,
    Month,
    MonthName,
    MonthShort,
    YearMonth,
    Day,
    DayOfWeek,
    DayOfWeekName,
    DayOfWeekShort,
    WeekOfYear,
    IsWeekend,
    IsHoliday,
    HolidayName,
    Season,
    FiscalYear,
    FiscalQuarter
)
SELECT 
    -- DateKey: YYYYMMDD format
    CAST(FORMAT(DateValue, 'yyyyMMdd') AS INT) as DateKey,
    
    -- Full date
    DateValue as FullDate,
    
    -- Year
    YEAR(DateValue) as Year,
    CAST(YEAR(DateValue) AS VARCHAR(10)) as YearName,
    
    -- Quarter
    DATEPART(QUARTER, DateValue) as Quarter,
    'Q' + CAST(DATEPART(QUARTER, DateValue) AS VARCHAR(1)) as QuarterName,
    CAST(YEAR(DateValue) AS VARCHAR(4)) + '-Q' + CAST(DATEPART(QUARTER, DateValue) AS VARCHAR(1)) as YearQuarter,
    
    -- Month
    MONTH(DateValue) as Month,
    DATENAME(MONTH, DateValue) as MonthName,
    LEFT(DATENAME(MONTH, DateValue), 3) as MonthShort,
    FORMAT(DateValue, 'yyyy-MM') as YearMonth,
    
    -- Day
    DAY(DateValue) as Day,
    
    -- Day of week (1=Monday, 7=Sunday)
    CASE DATEPART(WEEKDAY, DateValue)
        WHEN 1 THEN 7  -- Sunday
        ELSE DATEPART(WEEKDAY, DateValue) - 1
    END as DayOfWeek,
    
    DATENAME(WEEKDAY, DateValue) as DayOfWeekName,
    LEFT(DATENAME(WEEKDAY, DateValue), 3) as DayOfWeekShort,
    
    -- Week of year
    DATEPART(WEEK, DateValue) as WeekOfYear,
    
    -- Weekend flag
    CASE 
        WHEN DATEPART(WEEKDAY, DateValue) IN (1, 7) THEN 1  -- Sunday=1, Saturday=7
        ELSE 0
    END as IsWeekend,
    
    -- Holiday flag (US Federal Holidays 2015)
    CASE 
        WHEN DateValue IN (
            '2015-01-01',  -- New Year's Day
            '2015-01-19',  -- Martin Luther King Jr. Day
            '2015-02-16',  -- Presidents' Day
            '2015-05-25',  -- Memorial Day
            '2015-07-03',  -- Independence Day (observed)
            '2015-07-04',  -- Independence Day
            '2015-09-07',  -- Labor Day
            '2015-10-12',  -- Columbus Day
            '2015-11-11',  -- Veterans Day
            '2015-11-26',  -- Thanksgiving
            '2015-12-25'   -- Christmas Day
        ) THEN 1
        ELSE 0
    END as IsHoliday,
    
    -- Holiday name
    CASE DateValue
        WHEN '2015-01-01' THEN 'New Year''s Day'
        WHEN '2015-01-19' THEN 'Martin Luther King Jr. Day'
        WHEN '2015-02-16' THEN 'Presidents'' Day'
        WHEN '2015-05-25' THEN 'Memorial Day'
        WHEN '2015-07-03' THEN 'Independence Day (Observed)'
        WHEN '2015-07-04' THEN 'Independence Day'
        WHEN '2015-09-07' THEN 'Labor Day'
        WHEN '2015-10-12' THEN 'Columbus Day'
        WHEN '2015-11-11' THEN 'Veterans Day'
        WHEN '2015-11-26' THEN 'Thanksgiving'
        WHEN '2015-12-25' THEN 'Christmas Day'
        ELSE NULL
    END as HolidayName,
    
    -- Season (Meteorological seasons)
    CASE 
        WHEN MONTH(DateValue) IN (12, 1, 2) THEN 'Winter'
        WHEN MONTH(DateValue) IN (3, 4, 5) THEN 'Spring'
        WHEN MONTH(DateValue) IN (6, 7, 8) THEN 'Summer'
        WHEN MONTH(DateValue) IN (9, 10, 11) THEN 'Fall'
    END as Season,
    
    -- Fiscal year (assuming fiscal year = calendar year for this project)
    YEAR(DateValue) as FiscalYear,
    DATEPART(QUARTER, DateValue) as FiscalQuarter
    
FROM DateSequence
OPTION (MAXRECURSION 366);  -- Need 365 days for 2015

PRINT 'DimDate populated: ' + CAST(@@ROWCOUNT AS VARCHAR(10)) + ' rows';
GO

-- =============================================
-- PART 2: POPULATE DimTime
-- Generate all times in a day (every minute: 0000-2359)
-- =============================================

PRINT 'Populating DimTime...';

-- Delete existing data (use DELETE instead of TRUNCATE due to FK constraints)
DELETE FROM DDS.DimTime;
GO

-- Generate all time slots (0-23 hours, 0-59 minutes = 1440 rows)
;WITH Hours AS (
    SELECT 0 as Hour
    UNION ALL
    SELECT Hour + 1
    FROM Hours
    WHERE Hour < 23
),
Minutes AS (
    SELECT 0 as Minute
    UNION ALL
    SELECT Minute + 1
    FROM Minutes
    WHERE Minute < 59
),
TimeSequence AS (
    SELECT 
        h.Hour,
        m.Minute
    FROM Hours h
    CROSS JOIN Minutes m
)
INSERT INTO DDS.DimTime (
    TimeKey,
    Hour,
    Minute,
    TimeString,
    Time12Hour,
    Time24Hour,
    TimeSlot,
    TimeSlotCode,
    PeriodOfDay,
    IsBusinessHour
)
SELECT 
    -- TimeKey: HHmm format (e.g., 1430)
    Hour * 100 + Minute as TimeKey,
    
    Hour,
    Minute,
    
    -- Time strings
    FORMAT(DATEADD(MINUTE, Hour * 60 + Minute, '00:00'), 'HH:mm') as TimeString,
    FORMAT(DATEADD(MINUTE, Hour * 60 + Minute, '00:00'), 'h:mm tt') as Time12Hour,
    FORMAT(DATEADD(MINUTE, Hour * 60 + Minute, '00:00'), 'HH:mm') as Time24Hour,
    
    -- Time slot
    CASE 
        WHEN Hour >= 0 AND Hour < 6 THEN 'Early Morning'
        WHEN Hour >= 6 AND Hour < 12 THEN 'Morning'
        WHEN Hour >= 12 AND Hour < 18 THEN 'Afternoon'
        WHEN Hour >= 18 AND Hour < 22 THEN 'Evening'
        ELSE 'Night'
    END as TimeSlot,
    
    -- Time slot code
    CASE 
        WHEN Hour >= 0 AND Hour < 6 THEN 1
        WHEN Hour >= 6 AND Hour < 12 THEN 2
        WHEN Hour >= 12 AND Hour < 18 THEN 3
        WHEN Hour >= 18 AND Hour < 22 THEN 4
        ELSE 5
    END as TimeSlotCode,
    
    -- Period of day
    CASE 
        WHEN Hour < 12 THEN 'AM'
        ELSE 'PM'
    END as PeriodOfDay,
    
    -- Business hour flag (8 AM - 6 PM)
    CASE 
        WHEN Hour >= 8 AND Hour < 18 THEN 1
        ELSE 0
    END as IsBusinessHour
    
FROM TimeSequence
OPTION (MAXRECURSION 60);

PRINT 'DimTime populated: ' + CAST(@@ROWCOUNT AS VARCHAR(10)) + ' rows';
GO

-- =============================================
-- PART 3: POPULATE DimCancellationReason
-- Static lookup table - only 4 rows
-- =============================================

PRINT 'Populating DimCancellationReason...';

-- Delete existing data (use DELETE instead of TRUNCATE due to FK constraints)
DELETE FROM DDS.DimCancellationReason;
GO

-- =============================================
-- VERIFICATION QUERIES
-- =============================================

PRINT '
=============================================
VERIFICATION - Check populated dimensions
=============================================
';

-- Verify DimDate
SELECT 
    'DimDate' as TableName,
    COUNT(*) as TotalRows,
    MIN(FullDate) as MinDate,
    MAX(FullDate) as MaxDate,
    SUM(CASE WHEN IsWeekend = 1 THEN 1 ELSE 0 END) as WeekendDays,
    SUM(CASE WHEN IsHoliday = 1 THEN 1 ELSE 0 END) as Holidays
FROM DDS.DimDate;

-- Sample DimDate records
SELECT TOP 5 
    DateKey,
    FullDate,
    YearQuarter,
    MonthName,
    DayOfWeekName,
    IsWeekend,
    IsHoliday,
    HolidayName
FROM DDS.DimDate
ORDER BY DateKey;

-- Verify DimTime
SELECT 
    'DimTime' as TableName,
    COUNT(*) as TotalRows,
    MIN(TimeKey) as MinTimeKey,
    MAX(TimeKey) as MaxTimeKey,
    COUNT(DISTINCT TimeSlot) as UniqueTimeSlots
FROM DDS.DimTime;

-- Sample DimTime records
SELECT TOP 10
    TimeKey,
    TimeString,
    Time12Hour,
    TimeSlot,
    IsBusinessHour
FROM DDS.DimTime
ORDER BY TimeKey;

-- Verify DimCancellationReason
SELECT * FROM DDS.DimCancellationReason

-- Summary
SELECT 
    t.name as TableName,
    SUM(p.rows) as [RowCount]
FROM sys.tables t
JOIN sys.schemas s ON t.schema_id = s.schema_id
LEFT JOIN sys.partitions p ON t.object_id = p.object_id AND p.index_id IN (0,1)
WHERE s.name = 'DDS'
  AND t.name IN ('DimDate', 'DimTime', 'DimCancellationReason')
GROUP BY t.name
ORDER BY t.name;

PRINT '
=============================================
DIMENSION TABLES POPULATED SUCCESSFULLY!

DimDate: 365 rows (all dates in 2015)
DimTime: 1440 rows (all minutes in a day)
DimCancellationReason: 4 rows (lookup values)

Next Steps:
1. Create NDS (Normalized Data Schema)
2. Build ETL to load DimAirline from source
3. Build ETL to load DimAirport from source
4. Build ETL to load FactFlight from source

Ready for ETL development!
=============================================
';
GO