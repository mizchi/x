///|
pub struct Decoder[R] {
  priv read_controller : @io.BinaryReaderController
  priv inner : @core_gzip.StreamDecoder[R]
}

///|
#alias(new, deprecated)
pub fn[R] Decoder::Decoder(inner : R) -> Decoder[R] {
  Decoder::{
    read_controller: @io.BinaryReaderController(),
    inner: @core_gzip.StreamDecoder(inner),
  }
}

///|
impl[R : @io.BinaryReader] @io.BinaryReaderImpl for Decoder[R] with fn get_controller(
  self,
) {
  self.read_controller
}

///|
impl[R : @io.BinaryReader] @io.BinaryReaderImpl for Decoder[R] with fn raw_read_impl(
  self,
  dst,
  offset~,
  max_len~,
) {
  self.inner.read_into(dst.mut_view(start=offset, end=offset + max_len))
}

///|
// Core's StreamEncoder fixes the header fields. Replace the metadata bytes
// as they leave the encoder to preserve the options on this package's API.
struct HeaderWriter[W] {
  inner : W
  controller : @io.BinaryWriterController
  mtime : UInt32
  extra_flags : Byte
  operating_system : Byte
  mut header_bytes : Int32
}

///|
impl[W : @io.BinaryWriter] @io.BinaryWriterImpl for HeaderWriter[W] with fn name(
  _self,
) {
  "@gzip.HeaderWriter"
}

///|
impl[W : @io.BinaryWriter] @io.BinaryWriterImpl for HeaderWriter[W] with fn get_controller(
  self,
) {
  self.controller
}

///|
impl[W : @io.BinaryWriter] @io.BinaryWriterImpl for HeaderWriter[W] with fn raw_write_impl(
  self,
  buf,
  offset~,
  len~,
) {
  let header_len = if len < 10 - self.header_bytes {
    len
  } else {
    10 - self.header_bytes
  }
  if header_len > 0 {
    let header = Bytes::makei(header_len, i => {
      let position = self.header_bytes + i
      match position {
        4..<=7 => (self.mtime >> (8 * (position - 4))).to_byte()
        8 => self.extra_flags
        9 => self.operating_system
        _ => buf[offset + i]
      }
    })
    self.inner.write(header[:])
    self.header_bytes += header_len
    return header_len
  }
  self.inner.write(buf[offset:offset + len])
  len
}

///|
impl[W : @io.BinaryWriter] @io.BinaryWriterImpl for HeaderWriter[W] with fn flush_partial_data(
  self,
) {
  @io.BinaryWriter::flush_partial_data(self.inner)
}

///|
impl[W : @io.BinaryWriter] @io.BinaryWriter for HeaderWriter[W]

///|
pub struct Encoder[W] {
  priv write_controller : @io.BinaryWriterController
  priv inner : @core_gzip.StreamEncoder[HeaderWriter[W]]
}

///|
#alias(new, deprecated)
pub fn[W] Encoder::Encoder(
  inner : W,
  mtime~ : UInt32 = 0U,
  extra_flags~ : Byte = b'\x00',
  operating_system~ : Byte = b'\xff',
) -> Encoder[W] {
  {
    write_controller: @io.BinaryWriterController(),
    inner: @core_gzip.StreamEncoder({
      inner,
      controller: @io.BinaryWriterController(),
      mtime,
      extra_flags,
      operating_system,
      header_bytes: 0,
    }),
  }
}

///|
pub async fn[W : @io.BinaryWriter] Encoder::flush(self : Encoder[W]) -> Unit {
  self.inner.flush_partial_data()
}

///|
pub async fn[W : @io.BinaryWriter] Encoder::end(self : Encoder[W]) -> Unit {
  self.inner.end()
}

///|
impl[W : @io.BinaryWriter] @io.BinaryWriterImpl for Encoder[W] with fn raw_write_impl(
  self,
  buf,
  offset~,
  len~,
) {
  self.inner.write(buf[offset:offset + len])
  len
}

///|
pub impl[R : @io.BinaryReader] @io.BinaryReader for Decoder[R]

///|
pub extend Decoder with @io.BinaryReader::{
  read_into,
  read_at_least,
  peek,
  peek_at_least,
  read_exactly,
  drop_exactly,
  peek_exactly,
  drop_all,
  peek_until,
}

///|
pub impl[W : @io.BinaryWriter] @io.BinaryWriter for Encoder[W]

///|
pub extend Encoder with @io.BinaryWriter::{write_reader}

///|
impl[W : @io.BinaryWriter] @io.BinaryWriterImpl for Encoder[W] with fn get_controller(
  self,
) {
  self.write_controller
}

///|
impl[R : @io.BinaryReader] @io.BinaryReaderImpl for Decoder[R] with fn name(
  _self,
) {
  "@gzip.Decoder"
}

///|
impl[W : @io.BinaryWriter] @io.BinaryWriterImpl for Encoder[W] with fn name(
  _self,
) {
  "@gzip.Encoder"
}

///|
impl[W : @io.BinaryWriter] @io.BinaryWriterImpl for Encoder[W] with fn flush_partial_data(
  self,
) {
  self.inner.flush_partial_data()
}
