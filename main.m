% Obtain the audio sample and read from it
filename = input("Input the absolute path of the audio file: ", 's');

[y, Fs] = audioread(filename);

disp(['File Chosen: ', filename]);

% Noise filtering with FFT

% Uses the first channel if the audio was recorded with stereo
if size(y, 2) > 1
    y_mono = y(:, 1);
else
    y_mono = y;
end

% Compute the initial FFT
N = length(y_mono);
y_fft = fft(y_mono);

% Compute single-sided magnitude spectrum 
Point2 = abs(y_fft / N);
Point1 = Point2(1:floor(N/2)+1);
Point1(2:end-1) = 2 * Point1(2:end-1);

% Generate the frequency vector
freq = Fs * (0:(floor(N/2))) / N;

% Compute floor threshold and detect predictable spikes

N_std = 5; % magnitude > 5 standard deviations above mean
noise_floor_mean = mean(Point1);
noise_floor_std = std(Point1);
threshold = noise_floor_mean + (N_std * noise_floor_std);

[~, peak_indices] = findpeaks(Point1, 'MinPeakHeight', threshold);
spikes = freq(peak_indices);

% Looping through every detected spike
filtered_audio = y_mono;

for i = 1:length(spikes)
    f_notch = spikes(i);

    if f_notch <= 0, continue; end

    w0 = f_notch / (Fs / 2);

    if w0 >= 1, continue; end 

    bandwidth = w0 / 35; % larger denominator narrows the notch

    [b, a] = iirnotch(w0, bandwidth);

    filtered_audio = filter(b, a, filtered_audio);
end

disp(['Audio filtered. Detected and remove: ', num2str(length(spikes)), ' spike(s).']);

% Convert the remaining amplitude values into binary integers

y_int16 = int16(filtered_audio * 32767);

y_uint16 = typecast(y_int16, 'uint16'); % E

binary = dec2bin(y_uint16, 16);

binaries = reshape(binary.', 1, []); % Turns matrix into a single, continuous string of binary

disp(['Audio converted into binary. Total bits generated from sample: ', num2str(length(binaries))]);

% Extracting the Least Significant Bits

lsb_data = bitand(y_uint16, 1);
lsb_bin_matrix = dec2bin(lsb_data, 1);

entropy_bits = reshape(lsb_bin_matrix.', 1, []); % Turns matrix into a single continuous string

disp(['Entropy extracted. Extracted: ', num2str(length(entropy_bits)), ' bits.']);

% Applying SHA-256 from Java

chunkSizeBits = 256; % Break up the single string into blocks and hash each separately

numChunks = floor(length(entropy_bits) / chunkSizeBits);

md = java.security.MessageDigest.getInstance('SHA-256');

whitened = cell(1, numChunks);
byte_powers = 2.^(7:-1:0);

for i = 1:numChunks
    chunk = entropy_bits((i-1)*chunkSizeBits+1 : i*chunkSizeBits);

    numeric_bits = chunk - '0';
    bit_matrix = reshape(numeric_bits, 8, 32).';
    uint8_bytes = uint8(sum(bit_matrix .* byte_powers, 2));

    

    chunkBytes = bitStringToBytes(chunk);

    md.reset();
    hashBytes = md.digest(chunkBytes);

    uint8_hash = typecast(hashBytes, 'uint8');

    bin_rows = dec2bin(uint8_hash, 8);

    whitened{i} = reshape(bin_rows.', 1, []);
end

whitened_chunks = [whitened{:}];

disp(['Whitening complete. Generated: ', num2str(length(whitened_chunks)), ' pure random bits.']);

% Group bits into 8-bit/16-bit chunks

bit_size = 8; % can change to 16

total_usable_bits = floor(length(whitened_chunks) / bit_size) * bit_size;

if total_usable_bits < bit_size
    error("Sample too short. Not enough entropy.")
end

whitened_trimmed = whitened_chunks(1:total_usable_bits);

final_numeric_bits = whitened_trimmed - '0';
final_bit_matrix = reshape(final_numeric_bits, bit_size, []).';

group_powers = 2.^(bit_size-1:-1:0);

random_bytes = uint32(sum(final_bit_matrix .* group_powers, 2));

disp(['Successeful generation of ', num2str(length(random_bytes)), ' cryptographically sercure bytes.']);

