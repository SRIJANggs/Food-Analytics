USE food_delivery;
CREATE TABLE Customer (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(15),
    address VARCHAR(255),
    registration_date DATE
);
CREATE TABLE Restaurant (
    restaurant_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    location VARCHAR(100),
    cuisine VARCHAR(50),
    rating DECIMAL(2,1),

    CHECK (rating >= 0 AND rating <= 5)
);
CREATE TABLE Delivery_Partner (
    partner_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    phone VARCHAR(15),
    vehicle_type VARCHAR(30),
    rating DECIMAL(2,1),

    CHECK (rating >= 0 AND rating <= 5)
);
CREATE TABLE Menu_Item (
    item_id INT PRIMARY KEY,
    restaurant_id INT NOT NULL,
    item_name VARCHAR(100) NOT NULL,
    category VARCHAR(50),
    price DECIMAL(10,2) NOT NULL,
    availability BOOLEAN DEFAULT TRUE,

    FOREIGN KEY (restaurant_id)
        REFERENCES Restaurant(restaurant_id),

    CHECK (price >= 0)
);
CREATE TABLE Orders (
    order_id INT PRIMARY KEY,
    customer_id INT NOT NULL,
    restaurant_id INT NOT NULL,
    partner_id INT,
    order_date DATE NOT NULL,
    order_time TIME NOT NULL,
    delivery_time TIME,
    status VARCHAR(30) NOT NULL,
    total_amount DECIMAL(10,2) NOT NULL,

    FOREIGN KEY (customer_id)
        REFERENCES Customer(customer_id),

    FOREIGN KEY (restaurant_id)
        REFERENCES Restaurant(restaurant_id),

    FOREIGN KEY (partner_id)
        REFERENCES Delivery_Partner(partner_id),

    CHECK (total_amount >= 0),

    CHECK (status IN (
        'Pending',
        'Confirmed',
        'Preparing',
        'Out for Delivery',
        'Delivered',
        'Cancelled'
    ))
);
CREATE TABLE Order_Item (
    order_id INT,
    item_id INT,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,

    PRIMARY KEY (order_id, item_id),

    FOREIGN KEY (order_id)
        REFERENCES Orders(order_id),

    FOREIGN KEY (item_id)
        REFERENCES Menu_Item(item_id),

    CHECK (quantity > 0),
    CHECK (unit_price >= 0)
);
CREATE TABLE Payment (
    payment_id INT PRIMARY KEY,
    order_id INT NOT NULL UNIQUE,
    payment_method VARCHAR(30) NOT NULL,
    payment_status VARCHAR(30) NOT NULL,
    payment_date DATE,
    amount DECIMAL(10,2) NOT NULL,

    FOREIGN KEY (order_id)
        REFERENCES Orders(order_id),

    CHECK (amount >= 0),

    CHECK (payment_method IN (
        'UPI',
        'Card',
        'Cash',
        'Net Banking',
        'Wallet'
    )),

    CHECK (payment_status IN (
        'Pending',
        'Successful',
        'Failed',
        'Refunded'
    ))
);
CREATE TABLE Review (
    review_id INT PRIMARY KEY,
    order_id INT NOT NULL UNIQUE,
    customer_id INT NOT NULL,
    rating INT NOT NULL,
    review_text VARCHAR(500),
    review_date DATE,

    FOREIGN KEY (order_id)
        REFERENCES Orders(order_id),

    FOREIGN KEY (customer_id)
        REFERENCES Customer(customer_id),

    CHECK (rating BETWEEN 1 AND 5)
);
