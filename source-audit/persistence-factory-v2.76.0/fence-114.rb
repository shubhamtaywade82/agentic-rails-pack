RSpec.describe 'Action Text attachables' do
  it 'resolves an explicitly attachable record from its signed global id' do
    person = create(:person)
    html = %(<action-text-attachment sgid="#{person.attachable_sgid}"></action-text-attachment>)

    content = ActionText::Content.new(html)

    expect(content.attachables).to include(person)
  end
end
