import Foundation
import zlib

extension Data {
    func gzipCompressed() -> Data? {
        var stream = z_stream()
        let status = deflateInit2_(
            &stream,
            Z_BEST_SPEED,
            Z_DEFLATED,
            MAX_WBITS + 16,
            8,
            Z_DEFAULT_STRATEGY,
            ZLIB_VERSION,
            Int32(MemoryLayout<z_stream>.size)
        )
        guard status == Z_OK else { return nil }
        defer { deflateEnd(&stream) }

        var result = Data()
        var input = self
        let inputCount = input.count
        input.withUnsafeMutableBytes { ptr in
            stream.next_in = ptr.baseAddress?.assumingMemoryBound(to: Bytef.self)
            stream.avail_in = uInt(inputCount)
        }

        let chunkSize = 32_768
        repeat {
            var outputBuffer = [UInt8](repeating: 0, count: chunkSize)
            outputBuffer.withUnsafeMutableBytes { ptr in
                stream.next_out = ptr.baseAddress?.assumingMemoryBound(to: Bytef.self)
                stream.avail_out = uInt(chunkSize)
                deflate(&stream, Z_FINISH)
            }
            let written = chunkSize - Int(stream.avail_out)
            result.append(contentsOf: outputBuffer.prefix(written))
        } while stream.avail_out == 0

        return result
    }
}
