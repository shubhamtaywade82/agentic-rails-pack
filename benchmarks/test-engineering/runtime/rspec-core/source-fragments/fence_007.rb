expect { parser.call("invalid") }
  .to raise_error(ParseError, /unsupported format/)
